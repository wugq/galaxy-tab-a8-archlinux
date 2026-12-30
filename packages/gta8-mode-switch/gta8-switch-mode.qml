// The window of gta8-switch-mode. The arguments are the running mode, "tablet" or
// "desktop", and "fcitx" when Fcitx 5 is the input method. The exit status is the choice:
// 10 tablet, 11 desktop, 0 no change. A line "input-method: touch" or "input-method: fcitx"
// in the output is a choice of the input method.

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: window

    readonly property bool inDesktop: Qt.application.arguments.includes("desktop")
    property bool inFcitx: Qt.application.arguments.includes("fcitx")
    property bool desktopChosen: inDesktop

    title: "Switch Mode"
    width: Kirigami.Units.gridUnit * 26
    height: Kirigami.Units.gridUnit * (inDesktop ? 34 : 24)
    visible: true
    onClosing: Qt.exit(0)

    component Mode: Controls.RadioDelegate {
        id: mode

        property bool running

        Layout.fillWidth: true
        padding: Kirigami.Units.largeSpacing
        icon.width: Kirigami.Units.iconSizes.large
        icon.height: Kirigami.Units.iconSizes.large
        contentItem: RowLayout {
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                source: mode.icon.name
                implicitWidth: mode.icon.width
                implicitHeight: mode.icon.height
            }
            ColumnLayout {
                spacing: 0

                Kirigami.Heading {
                    Layout.fillWidth: true
                    level: 3
                    text: mode.running ? mode.text + " (now)" : mode.text
                    wrapMode: Text.Wrap
                }
                Controls.Label {
                    Layout.fillWidth: true
                    text: mode.Accessible.description
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    pageStack.initialPage: Kirigami.ScrollablePage {
        title: window.title

        ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            Mode {
                text: "Tablet"
                icon.name: "tablet"
                running: !window.inDesktop
                checked: running
                Accessible.description: "Plasma Mobile, for touch"
                onClicked: window.desktopChosen = false
            }
            Mode {
                text: "Desktop"
                icon.name: "computer"
                running: window.inDesktop
                checked: running
                Accessible.description: "Plasma desktop, for a keyboard and a mouse"
                onClicked: window.desktopChosen = true
            }

            // Only the desktop has a choice. It applies at once, and the window stays.
            ColumnLayout {
                visible: window.inDesktop
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Heading {
                    Layout.topMargin: Kirigami.Units.largeSpacing
                    level: 2
                    text: "Keyboard"
                }
                Mode {
                    text: "Touch keyboard"
                    icon.name: "input-keyboard-virtual"
                    running: !window.inFcitx
                    checked: running
                    Accessible.description: "Keys on the screen"
                    onClicked: {
                        window.inFcitx = false;
                        console.warn("input-method: touch");
                    }
                }
                Mode {
                    text: "Fcitx 5"
                    icon.name: "input-keyboard"
                    running: window.inFcitx
                    checked: running
                    Accessible.description: "Chinese with a real keyboard. Without one, the screen cannot be unlocked."
                    onClicked: {
                        window.inFcitx = true;
                        console.warn("input-method: fcitx");
                    }
                }
            }
        }

        footer: Controls.ToolBar {
            position: Controls.ToolBar.Footer
            contentItem: ColumnLayout {
                Controls.Label {
                    Layout.fillWidth: true
                    text: "The tablet restarts to change the mode. Save your work first."
                    wrapMode: Text.Wrap
                }
                RowLayout {
                    Layout.alignment: Qt.AlignRight

                    Controls.Button {
                        text: "Close"
                        icon.name: "dialog-close"
                        onClicked: Qt.exit(0)
                    }
                    Controls.Button {
                        text: "Restart"
                        icon.name: "system-reboot"
                        enabled: window.desktopChosen !== window.inDesktop
                        onClicked: Qt.exit(window.desktopChosen ? 11 : 10)
                    }
                }
            }
        }
    }
}
