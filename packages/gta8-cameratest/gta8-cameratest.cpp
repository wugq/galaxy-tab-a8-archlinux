// SPDX-License-Identifier: GPL-2.0-only
//
// Show the live picture of the cameras and what libcamera reports about it.

// libcamera has a function with the name of the keyword emit
#define QT_NO_KEYWORDS

#include <algorithm>
#include <cmath>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <stdexcept>
#include <vector>

#include <linux/dma-buf.h>
#include <sys/ioctl.h>
#include <sys/mman.h>

#include <QApplication>
#include <QBoxLayout>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusUnixFileDescriptor>
#include <QDateTime>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QLabel>
#include <QPainter>
#include <QPushButton>
#include <QScreen>
#include <QStandardPaths>
#include <QTimer>
#include <QWindow>

#include <libcamera/formats.h>
#include <libcamera/libcamera.h>

namespace lc = libcamera;
namespace controls = libcamera::controls;

// The pictures of one camera, from the constructor to the destructor. The functions run in
// the thread of the window. An error in the constructor is an exception with a text.
class Capture : public QObject {
public:
  using Show = std::function<void(const QImage &, const lc::ControlList &)>;

  Capture(std::shared_ptr<lc::Camera> camera, Show show)
      : m_camera(std::move(camera)), m_show(std::move(show)), m_allocator(m_camera) {
    // The system waits with the suspend until this is closed, which is after the stop
    QDBusInterface logind("org.freedesktop.login1", "/org/freedesktop/login1",
                          "org.freedesktop.login1.Manager", QDBusConnection::systemBus());
    m_inhibitor = QDBusReply<QDBusUnixFileDescriptor>(
        logind.call("Inhibit", "sleep", "Camera Test", "Stop the camera", "delay"));

    if (m_camera->acquire())
      throw std::runtime_error("The camera is not available. Another program may use it.");
    try {
      start();
    } catch (...) {
      stop();
      throw;
    }
  }

  ~Capture() override { stop(); }

  QString size() const { return QString::fromStdString(m_config->at(0).size.toString()); }

  // The pictures of the last second
  int rate() const {
    return std::count_if(m_times.begin(), m_times.end(),
                         [this](qint64 time) { return time > m_clock.elapsed() - 1000; });
  }

  uint64_t shown = 0;
  uint64_t lost = 0;

private:
  struct Memory {
    int fd;
    uchar *data;
    size_t length;
  };

  void start() {
    m_config = m_camera->generateConfiguration({lc::StreamRole::Viewfinder});
    if (!m_config)
      throw std::runtime_error("The camera has no configuration.");
    lc::StreamConfiguration &stream = m_config->at(0);
    stream.pixelFormat = lc::formats::XRGB8888;
    stream.size = {1280, 960};
    if (m_config->validate() == lc::CameraConfiguration::Invalid ||
        stream.pixelFormat != lc::formats::XRGB8888 || m_camera->configure(m_config.get()))
      throw std::runtime_error("The camera does not accept the configuration.");

    if (m_allocator.allocate(stream.stream()) < 0)
      throw std::runtime_error("There is no memory for the pictures.");
    for (const auto &buffer : m_allocator.buffers(stream.stream())) {
      const auto &plane = buffer->planes()[0];
      const size_t length = plane.offset + plane.length;
      void *data = mmap(nullptr, length, PROT_READ, MAP_SHARED, plane.fd.get(), 0);
      if (data == MAP_FAILED)
        throw std::runtime_error("The memory of the pictures is not readable.");
      m_memory[buffer.get()] = {plane.fd.get(), static_cast<uchar *>(data), length};
      m_requests.push_back(m_camera->createRequest());
      if (!m_requests.back() || m_requests.back()->addBuffer(stream.stream(), buffer.get()))
        throw std::runtime_error("The camera does not accept the memory.");
    }

    // This signal comes in a thread of libcamera
    m_camera->requestCompleted.connect(this, [this](lc::Request *request) {
      if (request->status() == lc::Request::RequestComplete)
        QMetaObject::invokeMethod(this, [=, this] { completed(request); }, Qt::QueuedConnection);
    });

    lc::ControlList settings(m_camera->controls());
    if (m_camera->controls().count(&controls::AfMode))
      settings.set(controls::AfMode, controls::AfModeContinuous);
    m_clock.start();
    if (m_camera->start(&settings))
      throw std::runtime_error("The camera does not start.");
    for (const auto &request : m_requests)
      m_camera->queueRequest(request.get());
  }

  void stop() {
    m_camera->stop();
    m_camera->requestCompleted.disconnect();
    m_requests.clear();
    for (const auto &[buffer, memory] : m_memory)
      munmap(memory.data, memory.length);
    if (m_config)
      m_allocator.free(m_config->at(0).stream());
    m_camera->release();
  }

  void completed(lc::Request *request) {
    const lc::FrameBuffer *buffer = request->buffers().begin()->second;
    const lc::StreamConfiguration &stream = m_config->at(0);
    const Memory &memory = m_memory.at(buffer);

    // The numbers of the pictures have a gap if there was no free memory in time
    const unsigned int sequence = buffer->metadata().sequence;
    if (shown)
      lost += sequence - m_sequence - 1;
    m_sequence = sequence;
    shown++;
    m_times.push_back(m_clock.elapsed());
    if (m_times.size() > 100)
      m_times.pop_front();

    dma_buf_sync sync{DMA_BUF_SYNC_START | DMA_BUF_SYNC_READ};
    ioctl(memory.fd, DMA_BUF_IOCTL_SYNC, &sync);
    const QImage image = QImage(memory.data + buffer->planes()[0].offset, stream.size.width,
                                stream.size.height, stream.stride, QImage::Format_RGB32)
                             .copy();
    sync.flags = DMA_BUF_SYNC_END | DMA_BUF_SYNC_READ;
    ioctl(memory.fd, DMA_BUF_IOCTL_SYNC, &sync);

    m_show(image, request->metadata());
    request->reuse(lc::Request::ReuseBuffers);
    m_camera->queueRequest(request);
  }

  QDBusUnixFileDescriptor m_inhibitor;
  std::shared_ptr<lc::Camera> m_camera;
  Show m_show;
  lc::FrameBufferAllocator m_allocator;
  std::unique_ptr<lc::CameraConfiguration> m_config;
  std::map<const lc::FrameBuffer *, Memory> m_memory;
  std::vector<std::unique_ptr<lc::Request>> m_requests;
  QElapsedTimer m_clock;
  std::deque<qint64> m_times;
  unsigned int m_sequence = 0;
};

// A picture as large as possible, turned clockwise and then mirrored
class View : public QWidget {
public:
  void show(const QImage &image, int angle, bool mirrored) {
    m_image = image;
    m_angle = angle;
    m_mirrored = mirrored;
    update();
  }

protected:
  void paintEvent(QPaintEvent *) override {
    QPainter painter(this);
    painter.fillRect(rect(), Qt::black);
    if (m_image.isNull())
      return;
    const QSize turned = m_angle % 180 ? m_image.size().transposed() : m_image.size();
    const double scale =
        std::min(double(width()) / turned.width(), double(height()) / turned.height());
    painter.translate(rect().center());
    painter.scale(m_mirrored ? -scale : scale, scale);
    painter.rotate(m_angle);
    painter.drawImage(QPointF(-m_image.width() / 2.0, -m_image.height() / 2.0), m_image);
  }

private:
  QImage m_image;
  int m_angle = 0;
  bool m_mirrored = false;
};

class Window : public QWidget {
public:
  explicit Window(const std::vector<std::shared_ptr<lc::Camera>> &cameras) : m_cameras(cameras) {
    setWindowTitle("Camera Test");
    m_text.setWordWrap(true);
    m_text.setTextInteractionFlags(Qt::NoTextInteraction);
    for (QPushButton *button : {&m_main, &m_switch})
      button->setMinimumHeight(64);

    auto *side = new QVBoxLayout;
    side->addWidget(&m_text, 1);
    side->addWidget(&m_main);
    side->addWidget(&m_switch);
    m_layout.addWidget(&m_view, 3);
    m_layout.addLayout(side, 1);

    connect(&m_main, &QPushButton::clicked, this, [this] {
      if (m_capture) {
        save();
      } else {
        m_stored.clear();
        m_error.clear();
      }
      follow();
    });
    connect(&m_switch, &QPushButton::clicked, this, [this] {
      m_capture.reset();
      m_stored.clear();
      m_error.clear();
      m_index = (m_index + 1) % m_cameras.size();
      follow();
    });
    connect(&m_timer, &QTimer::timeout, this, &Window::write);
    m_timer.start(500);

    // The window is disabled during the suspend. This is a slot that every widget has.
    QDBusConnection::systemBus().connect("org.freedesktop.login1", "/org/freedesktop/login1",
                                         "org.freedesktop.login1.Manager", "PrepareForSleep", this,
                                         SLOT(setDisabled(bool)));
  }

  ~Window() override { m_capture.reset(); }

protected:
  bool event(QEvent *event) override {
    const bool result = QWidget::event(event);
    if (event->type() == QEvent::Show)
      windowHandle()->installEventFilter(this);
    if (event->type() == QEvent::Hide || event->type() == QEvent::EnabledChange)
      follow();
    return result;
  }

  bool eventFilter(QObject *, QEvent *event) override {
    // Later, when the window has handled the event itself
    if (event->type() == QEvent::Expose)
      QMetaObject::invokeMethod(this, [this] { follow(); }, Qt::QueuedConnection);
    return false;
  }

  void resizeEvent(QResizeEvent *) override {
    m_layout.setDirection(width() > height() ? QBoxLayout::LeftToRight : QBoxLayout::TopToBottom);
  }

private:
  const lc::Camera &camera() const { return *m_cameras[m_index]; }

  bool front() const {
    return camera().properties().get(lc::properties::Location) ==
           lc::properties::CameraLocationFront;
  }

  // How far a picture has to be turned clockwise for the screen as it is now. The camera gives
  // its part counterclockwise. The front camera looks the other way, so the turn of the tablet
  // has the opposite direction there.
  int angle() const {
    // QScreen::nativeOrientation() follows the rotation on Wayland. The physical size does not.
    const QSizeF size = screen()->physicalSize();
    const int turned = screen()->angleBetween(
        size.height() > size.width() ? Qt::PortraitOrientation : Qt::LandscapeOrientation,
        screen()->orientation());
    return (720 - camera().properties().get(lc::properties::Rotation).value_or(0) +
            (front() ? -turned : turned)) %
           360;
  }

  // Start or stop the camera, as the state of the window needs it
  void follow() {
    const bool wanted = isVisible() && isEnabled() && windowHandle() &&
                        windowHandle()->isExposed() && m_stored.isEmpty() && m_error.isEmpty();
    if (!wanted) {
      m_capture.reset();
    } else if (!m_capture) {
      m_image = {};
      m_metadata.clear();
      m_view.show({}, 0, false);
      try {
        m_capture = std::make_unique<Capture>(
            m_cameras[m_index], [this](const QImage &image, const lc::ControlList &metadata) {
              m_image = image;
              // Not all pictures have all values
              m_metadata.merge(metadata, lc::ControlList::MergePolicy::OverwriteExisting);
              m_view.show(image, angle(), front());
            });
      } catch (const std::exception &error) {
        m_error = error.what();
      }
    }
    write();
  }

  void save() {
    if (m_image.isNull())
      return;
    const QString directory = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    QFile file(directory + "/cameratest-" +
               QDateTime::currentDateTime().toString("yyyyMMdd-HHmmss-zzz") + ".jpg");
    QDir().mkpath(directory);
    if (!file.open(QIODevice::WriteOnly | QIODevice::NewOnly)) {
      m_error = "Not saved: " + file.fileName() + "\n" + file.errorString();
      return;
    }
    const bool written =
        m_image.transformed(QTransform().rotate(angle())).save(&file, "JPG", 90) && file.flush();
    file.close();
    // What the window shows now is the file, not the picture in memory
    const QImage stored(file.fileName());
    if (!written || file.error() || stored.isNull()) {
      m_error = "Not saved: " + file.fileName() + "\n" + file.errorString();
      file.remove();
      return;
    }
    m_stored = file.fileName();
    m_view.show(stored, 0, false);
  }

  void write() {
    m_main.setText(!m_error.isEmpty()    ? "Try again"
                   : !m_stored.isEmpty() ? "Back to live picture"
                                         : "Save picture");
    m_switch.setText(front() ? "Rear camera" : "Front camera");
    m_switch.setVisible(m_cameras.size() > 1);
    if (!m_error.isEmpty()) {
      m_text.setText("Error\n\n" + m_error);
    } else if (!m_stored.isEmpty()) {
      const QFileInfo file(m_stored);
      m_text.setText(
          QString("Saved picture\n\n%1\n\n%2 KiB").arg(file.filePath()).arg(file.size() / 1024));
    } else if (m_capture) {
      const auto number = [](const auto &value, const char *unit, int digits) {
        return value ? QString::number(*value, 'f', digits) + unit : QString("not reported");
      };
      const auto exposure = m_metadata.get(controls::ExposureTime);
      m_text.setText(
          QString("%1 camera, live\n\nSensor: %2\nSize: %3\nPictures per second: %4\n"
                  "Pictures: %5\nLost: %6\n\nExposure: %7\nGain: %8\n"
                  "Color temperature: %9\nLens position: %10")
              .arg(front() ? "Front" : "Rear")
              .arg(QString::fromStdString(std::string(
                  camera().properties().get(lc::properties::Model).value_or("unknown"))))
              .arg(m_capture->size())
              .arg(m_capture->rate())
              .arg(m_capture->shown)
              .arg(m_capture->lost)
              .arg(exposure ? QString::number(*exposure / 1000.0, 'f', 1) + " ms" : "not reported")
              .arg(number(m_metadata.get(controls::AnalogueGain), "", 1))
              .arg(number(m_metadata.get(controls::ColourTemperature), " K", 0))
              .arg(number(m_metadata.get(controls::LensPosition), "", 2)));
    }
  }

  const std::vector<std::shared_ptr<lc::Camera>> m_cameras;
  size_t m_index = 0;
  std::unique_ptr<Capture> m_capture;
  QImage m_image;
  lc::ControlList m_metadata{controls::controls};
  QString m_stored;
  QString m_error;
  QTimer m_timer;
  QBoxLayout m_layout{QBoxLayout::LeftToRight, this};
  View m_view;
  QLabel m_text;
  QPushButton m_main;
  QPushButton m_switch;
};

int main(int argc, char **argv) {
  QApplication app(argc, argv);
  app.setDesktopFileName("gta8-cameratest");

  lc::CameraManager manager;
  manager.start();
  auto cameras = manager.cameras();
  if (cameras.empty()) {
    QLabel label(
        "libcamera finds no camera.\n\nClose other programs that use a camera, and start this one "
        "again.\nThe package libcamera has to be the one of this repository.");
    label.setWordWrap(true);
    label.setAlignment(Qt::AlignCenter);
    label.showMaximized();
    return app.exec();
  }
  // The rear camera first
  std::stable_partition(cameras.begin(), cameras.end(), [](const auto &camera) {
    return camera->properties().get(lc::properties::Location) == lc::properties::CameraLocationBack;
  });

  Window window(cameras);
  window.showMaximized();
  return app.exec();
}
