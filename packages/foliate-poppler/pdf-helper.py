#!/usr/bin/python3
"""Render the pages of one PDF file with Poppler for Foliate.

Foliate starts this program in a sandbox, see src/poppler.js. A request is a line of
JSON on the standard input. The answer on the standard output is a line of JSON with
the size of the data, and the data. A program of its own keeps Foliate usable while a
page is drawn, and a damaged file ends only this program.
"""

import ctypes
import gc
import heapq
import json
import math
import os
import resource
import signal
import struct
import sys
import threading
import zlib
from collections import OrderedDict

import cairo
import gi

gi.require_version("Poppler", "0.18")
from gi.repository import GLib, Poppler  # noqa: E402

MIB = 1 << 20
# The tablet has 3.3 GB of memory, and a file can ask for any amount.
MAX_DATA = 384 * MIB
# Poppler keeps fonts and objects of the pages it has seen. Open the file again when
# the process is larger than this.
MAX_RSS = 256 * MIB
MAX_CACHE = 32 * MIB
# 4 bytes per pixel in here, and 4 more in the web process. Foliate asks for at most
# 6 million pixels.
MAX_PIXELS = 7 * MIB
# the limit of cairo is 32767
MAX_SIDE = 16384
MAX_SECONDS = 20
# A page that is drawn in advance must not keep the reader waiting for so long.
MAX_SECONDS_AHEAD = 5
MAX_OUTLINE = 20000
MAX_DEPTH = 32
MAX_WORDS = 20000

VISIBLE, BACKGROUND = 0, 1


class Queue:
    """The requests, the visible pages first, and the pages to draw in advance."""

    def __init__(self):
        self.ready = threading.Condition()
        self.requests = []
        self.ahead = []
        self.count = 0

    def put(self, request):
        with self.ready:
            self.count += 1
            priority = request.get("priority", VISIBLE)
            heapq.heappush(self.requests, (priority, self.count, request))
            self.ready.notify()

    def cancel(self, key):
        """Remove the images with this key and return their requests."""
        with self.ready:
            found = [x for x in self.requests if x[2].get("key") == key]
            for entry in found:
                self.requests.remove(entry)
            heapq.heapify(self.requests)
        return [x[2] for x in found]

    def set_ahead(self, jobs):
        with self.ready:
            self.ahead = jobs
            self.ready.notify()

    def get(self):
        """Return a request, or a page to draw in advance when there is none."""
        with self.ready:
            while not self.requests and not self.ahead:
                self.ready.wait()
            if self.requests:
                return heapq.heappop(self.requests)[2], None
            return None, self.ahead.pop(0)


class Cache:
    """The data used last, up to a number of bytes."""

    def __init__(self, limit):
        self.limit = limit
        self.size = 0
        self.items = OrderedDict()

    def get(self, key):
        if key in self.items:
            self.items.move_to_end(key)
        return self.items.get(key)

    def put(self, key, data):
        if len(data) > self.limit // 2 or key in self.items:
            return
        self.items[key] = data
        self.size += len(data)
        while self.size > self.limit:
            self.size -= len(self.items.popitem(last=False)[1])


def encode_png(surface, width, height):
    """Encode fast. cairo's own function takes several times longer."""
    surface.flush()
    # The step below is 20 times slower with the memoryview itself.
    data = bytes(surface.get_data())
    stride = surface.get_stride()
    # ARGB32 is B, G, R, A in memory
    blue, green, red = (data[i::4] for i in range(3))
    if red == green == blue:
        color, size, pixels = 0, 1, red
    else:
        color, size = 2, 3
        pixels = bytearray(3 * len(red))
        pixels[0::3], pixels[1::3], pixels[2::3] = red, green, blue
    line = stride // 4 * size
    pixels = memoryview(pixels)
    packer = zlib.compressobj(1)
    parts = []
    for y in range(height):
        parts.append(packer.compress(b"\0"))
        parts.append(packer.compress(pixels[y * line : y * line + width * size]))
    parts.append(packer.flush())

    def chunk(name, body):
        crc = zlib.crc32(body, zlib.crc32(name))
        return struct.pack(">I", len(body)) + name + body + struct.pack(">I", crc)

    header = struct.pack(">IIBBBBB", width, height, 8, color, 0, 0, 0)
    return b"".join(
        (
            b"\x89PNG\r\n\x1a\n",
            chunk(b"IHDR", header),
            chunk(b"IDAT", b"".join(parts)),
            chunk(b"IEND", b""),
        )
    )


def is_cjk(char):
    return "\u2e80" <= char <= "\ud7ff" or "\uf900" <= char <= "\ufaff" or char >= "\uff00"


def join_dots(line):
    """Join the dots before the page numbers of a table of contents to one word."""
    result = []
    for word in line:
        if result and not word[0].strip(". ") and not result[-1][0].strip(". "):
            last = result[-1]
            last[0] += word[0]
            last[1:] = [
                min(last[1], word[1]),
                min(last[2], word[2]),
                max(last[3], word[3]),
                max(last[4], word[4]),
            ]
        else:
            result.append(word)
    return result


def split_words(text, boxes):
    """Return lines of words, each with its box and the space that follows it."""
    lines, line, word = [], [], None
    count = 0
    for char, box in zip(text, boxes):
        if char.isspace():
            if word:
                # A line break between two Chinese characters is not a space.
                space = "" if char == "\n" and is_cjk(word[0][-1]) else " "
                word[0] += space
                line.append(word)
                word = None
                count += 1
            if char == "\n" and line:
                lines.append(line)
                line = []
            if count >= MAX_WORDS:
                break
        elif char.isprintable():
            if word:
                word[0] += char
                word[1] = min(word[1], box.x1)
                word[2] = min(word[2], box.y1)
                word[3] = max(word[3], box.x2)
                word[4] = max(word[4], box.y2)
            else:
                word = [char, box.x1, box.y1, box.x2, box.y2]
    if word:
        line.append(word)
    if line:
        lines.append(line)
    lines = [join_dots(line) for line in lines]
    for line in lines:
        for word in line:
            word[1:] = [round(x, 2) if math.isfinite(x) else 0 for x in word[1:]]
    return lines


class Document:
    def __init__(self, path):
        self.uri = GLib.filename_to_uri(path, None)
        self.pages = 0
        self.open()

    def open(self):
        self.document = Poppler.Document.new_from_file(self.uri, None)
        self.pages = self.document.get_n_pages()

    def get_page(self, index):
        page = self.document.get_page(index)
        if not page:
            raise ValueError("the page is damaged")
        return page

    def trim(self):
        """Give memory back when there is too much of it in use."""
        with open("/proc/self/statm", encoding="ascii") as file:
            size = int(file.read().split()[1]) * resource.getpagesize()
        if size > MAX_RSS:
            self.document = None
            gc.collect()
            ctypes.CDLL(None).malloc_trim(0)
            self.open()

    def find_dest(self, action):
        """Return the destination that an action goes to, or None."""
        if action.any.type != Poppler.ActionType.GOTO_DEST:
            return None
        dest = action.goto_dest.dest
        if dest and dest.type == Poppler.DestType.NAMED:
            dest = self.document.find_dest(dest.named_dest)
        if not dest or not 1 <= dest.page_num <= self.pages:
            return None
        return dest

    def find_href(self, action):
        try:
            return self.find_target(action)
        except UnicodeDecodeError:
            # PyGObject cannot read names and addresses that are not UTF-8.
            return None

    def find_target(self, action):
        dest = self.find_dest(action)
        if dest:
            href = f"#page={dest.page_num}"
            # These are bit fields. PyGObject returns all of them as the first one.
            has_left = dest.change_left & 1
            has_top = dest.change_top or dest.change_left & 2
            if has_top and math.isfinite(dest.top) and math.isfinite(dest.left):
                href += f"&top={dest.top:.0f}&left={dest.left if has_left else 0:.0f}"
            return href
        if action.any.type == Poppler.ActionType.URI:
            uri = action.uri.uri or ""
            # The other schemes start programs or open local files.
            if uri.lower().startswith(("http://", "https://", "mailto:")):
                return uri
        return None

    def outline(self):
        count = 0

        def walk(entry, depth):
            nonlocal count
            items = []
            while entry and count < MAX_OUTLINE:
                count += 1
                action = entry.get_action()
                item = {"label": action.any.title or "", "href": self.find_href(action)}
                child = entry.get_child() if depth < MAX_DEPTH else None
                if child:
                    item["subitems"] = walk(child, depth + 1)
                items.append(item)
                if not entry.next():
                    break
            return items

        try:
            root = Poppler.IndexIter.new(self.document)
        except TypeError:
            # what PyGObject makes of NULL: there is no outline
            return []
        return walk(root, 0)

    def xmp(self):
        try:
            return self.document.get_metadata()
        except UnicodeDecodeError:
            return None

    def info(self):
        document = self.document
        return {
            "pages": self.pages,
            "title": document.get_title(),
            "author": document.get_author(),
            "subject": document.get_subject(),
            "xmp": self.xmp(),
            "toc": self.outline(),
        }

    def page(self, index):
        page = self.get_page(index)
        width, height = page.get_size()
        found, boxes = page.get_text_layout()
        links = []
        for link in page.get_link_mapping():
            href = self.find_href(link.action)
            if href:
                # The origin of links is at the bottom, that of the text at the top.
                area = link.area
                box = (area.x1, height - area.y2, area.x2, height - area.y1)
                links.append([href, *(round(x, 2) for x in box)])
        return {
            "width": width,
            "height": height,
            "lines": split_words(page.get_text() or "", boxes) if found else [],
            "links": links,
        }

    def image(self, index, scale, clip=None):
        """Draw a page with scale in pixels per point, or a part of it in pixels."""
        page = self.get_page(index)
        width, height = page.get_size()
        if clip:
            left, top, columns, rows = clip
            if min(columns, rows) < 1 or max(columns, rows) > MAX_SIDE:
                raise ValueError("wrong size")
            if columns * rows > MAX_PIXELS:
                raise ValueError("the part is too large")
        else:
            scale = min(
                scale,
                math.sqrt(MAX_PIXELS / (width * height)),
                MAX_SIDE / max(width, height),
            )
            left, top = 0, 0
            columns = max(1, round(width * scale))
            rows = max(1, round(height * scale))
        surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, columns, rows)
        context = cairo.Context(surface)
        context.set_source_rgb(1, 1, 1)
        context.paint()
        context.translate(-left, -top)
        if clip:
            context.scale(scale, scale)
        else:
            context.scale(columns / width, rows / height)
        page.render(context)
        data = encode_png(surface, columns, rows)
        surface.finish()
        return data


class Server:
    def __init__(self, path):
        self.queue = Queue()
        self.images = Cache(MAX_CACHE)
        self.texts = Cache(MAX_CACHE // 8)
        self.lock = threading.Lock()
        self.path = path
        self.document = None

    def answer(self, request, data=b"", kind="application/json", error=None):
        header = {"id": request["id"], "size": len(data), "type": kind, "error": error}
        with self.lock:
            sys.stdout.buffer.write(json.dumps(header).encode() + b"\n")
            sys.stdout.buffer.write(data)
            sys.stdout.buffer.flush()

    def read(self):
        for line in sys.stdin.buffer:
            request = json.loads(line)
            if request["op"] == "cancel":
                for found in self.queue.cancel(request["key"]):
                    self.answer(found, error="cancelled")
                self.answer(request)
            elif request["op"] == "ahead":
                scale = request["scale"]
                self.queue.set_ahead([(x, scale) for x in request["pages"]])
                self.answer(request)
            else:
                self.queue.put(request)
        # Foliate has closed the document.
        os._exit(0)

    def get_text(self, index):
        data = self.texts.get(index)
        if data is None:
            data = json.dumps(self.document.page(index)).encode()
            self.texts.put(index, data)
        return data

    def get_image(self, index, scale, clip=None):
        key = (index, scale, clip)
        data = self.images.get(key)
        if data is None:
            data = self.document.image(index, scale, clip)
            self.images.put(key, data)
        return data

    def get_info(self):
        try:
            if not self.document:
                self.document = Document(self.path)
            return self.document.info()
        except GLib.Error as error:
            if error.matches(Poppler.error_quark(), Poppler.Error.ENCRYPTED):
                return {"error": "The PDF file is protected with a password"}
            return {"error": f"Poppler cannot open the PDF file: {error.message}"}

    def handle(self, request):
        if request["op"] == "info":
            self.answer(request, json.dumps(self.get_info()).encode())
            return
        if not self.document:
            self.document = Document(self.path)
        if not 0 <= request["page"] < self.document.pages:
            raise ValueError("no such page")
        if request["op"] == "page":
            self.answer(request, self.get_text(request["page"]))
        elif request["op"] == "image":
            clip = request.get("clip")
            clip = tuple(clip) if clip else None
            data = self.get_image(request["page"], request["scale"], clip)
            self.answer(request, data, "image/png")
        else:
            raise ValueError("no such operation")

    def run(self):
        threading.Thread(target=self.read, daemon=True).start()
        while True:
            request, ahead = self.queue.get()
            # The signal ends the program when a damaged page takes forever.
            signal.alarm(MAX_SECONDS if request else MAX_SECONDS_AHEAD)
            try:
                if request:
                    self.handle(request)
                elif self.document and 0 <= ahead[0] < self.document.pages:
                    self.get_text(ahead[0])
                    self.get_image(*ahead)
                if self.document:
                    self.document.trim()
            except (GLib.Error, cairo.Error, MemoryError, ValueError, ArithmeticError) as error:
                if request:
                    self.answer(request, error=str(error) or type(error).__name__)
            signal.alarm(0)


if __name__ == "__main__":
    resource.setrlimit(resource.RLIMIT_DATA, (MAX_DATA, MAX_DATA))
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    Server(sys.argv[1]).run()
