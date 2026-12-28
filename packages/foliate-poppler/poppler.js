import Gio from 'gi://Gio'
import GLib from 'gi://GLib'

// The PDF files are drawn by a helper program, see `pdf-helper.py`. The reader gets
// the pages from `foliate:///pdf/`, see `foliate-js/pdf.js`.

Gio._promisify(Gio.InputStream.prototype, 'read_bytes_async', 'read_bytes_finish')
Gio._promisify(Gio.DataInputStream.prototype, 'read_line_async', 'read_line_finish')

const MAX_CHUNK = 256 * 1024
const MAX_CRASHES = 20
// much more than any answer of the helper, which is not trusted
const MAX_SIZE = 64 * 1024 * 1024

const isPDF = path => {
    const stream = Gio.File.new_for_path(path).read(null)
    const bytes = stream.read_bytes(5, null).toArray()
    stream.close(null)
    return new TextDecoder().decode(bytes) === '%PDF-'
}

// A PDF file is untrusted input. The helper sees the file, the programs and the fonts
// of the system, and nothing else: no network, no home directory.
const getCommand = path => [
    'bwrap', '--unshare-all', '--die-with-parent', '--new-session', '--clearenv',
    '--setenv', 'PATH', '/usr/bin',
    '--setenv', 'HOME', '/tmp',
    '--setenv', 'LC_ALL', 'C.UTF-8',
    // each thread of glibc reserves memory of its own
    '--setenv', 'MALLOC_ARENA_MAX', '2',
    '--ro-bind', '/usr', '/usr',
    '--symlink', 'usr/bin', '/bin',
    '--symlink', 'usr/lib', '/lib',
    '--symlink', 'usr/lib', '/lib64',
    '--ro-bind-try', '/etc/ld.so.cache', '/etc/ld.so.cache',
    '--ro-bind-try', '/etc/fonts', '/etc/fonts',
    '--ro-bind-try', '/var/cache/fontconfig', '/var/cache/fontconfig',
    '--proc', '/proc', '--dev', '/dev', '--tmpfs', '/tmp',
    '--ro-bind', pkg.pdfhelper, '/pdf-helper.py',
    '--ro-bind', path, '/document.pdf',
    '/usr/bin/python3', '-I', '/pdf-helper.py', '/document.pdf',
]

export class PDFServer {
    #path
    #process
    #pending = new Map()
    #lastID = 0
    #crashes = 0
    get running() {
        return !!this.#process
    }
    // the helper starts with the first request, so not for the other formats
    open(path) {
        this.close()
        this.#path = path
        this.#crashes = 0
    }
    close() {
        const process = this.#process
        this.#process = null
        this.#path = null
        process?.force_exit()
        this.#rejectAll()
    }
    #rejectAll() {
        const pending = Array.from(this.#pending.values())
        this.#pending.clear()
        for (const { reject } of pending) reject(new Error('The PDF helper has stopped'))
    }
    #start() {
        // a book of another format can contain a link to `/pdf/`
        if (!this.#path || !isPDF(this.#path)) throw new Error('No PDF file')
        if (this.#crashes > MAX_CRASHES) throw new Error('The PDF helper stops too often')
        const process = Gio.Subprocess.new(getCommand(this.#path),
            Gio.SubprocessFlags.STDIN_PIPE | Gio.SubprocessFlags.STDOUT_PIPE)
        this.#process = process
        this.#read(process)
            .catch(e => console.warn(e))
            .then(() => {
                process.force_exit()
                // closed, or already replaced
                if (this.#process !== process) return
                this.#crashes++
                this.#process = null
                this.#rejectAll()
            })
    }
    async #read(process) {
        const stream = new Gio.DataInputStream({ base_stream: process.get_stdout_pipe() })
        const decoder = new TextDecoder()
        for (;;) {
            const [line] = await stream.read_line_async(GLib.PRIORITY_DEFAULT, null)
            if (!line) return
            const { id, size, type, error } = JSON.parse(decoder.decode(line))
            if (!(size >= 0 && size <= MAX_SIZE)) throw new Error('Wrong answer of the PDF helper')
            const body = new Gio.MemoryInputStream()
            for (let left = size; left > 0;) {
                const bytes = await stream.read_bytes_async(
                    Math.min(left, MAX_CHUNK), GLib.PRIORITY_DEFAULT, null)
                if (!bytes.get_size()) return
                body.add_bytes(bytes)
                left -= bytes.get_size()
            }
            const promise = this.#pending.get(id)
            this.#pending.delete(id)
            if (error) promise?.reject(new Error(error))
            else {
                if (type === 'image/png') this.#crashes = 0
                promise?.resolve({ body, size, type })
            }
        }
    }
    #request(params) {
        if (!this.#process) this.#start()
        const id = ++this.#lastID
        return new Promise((resolve, reject) => {
            this.#pending.set(id, { resolve, reject })
            this.#process.get_stdin_pipe().write_all(
                new TextEncoder().encode(JSON.stringify({ id, ...params }) + '\n'), null)
        })
    }
    // answer a request of the web view for `/pdf/<operation>/<arguments>`
    respond(req) {
        const [, , op, ...args] = req.get_path().split('/')
        const [a, b, c, d] = args.map(Number)
        const params = op === 'page' ? { page: a, priority: b }
            : op === 'image' ? { page: a, scale: b, priority: c, key: d,
                clip: args[4]?.split(',').map(Number) }
            : op === 'cancel' ? { key: a }
            : op === 'ahead' ? { scale: a, pages: args[1].split(',').map(Number) }
            : {}
        this.#request({ op, ...params })
            .then(({ body, size, type }) => req.finish(body, size, type))
            .catch(e => req.finish_error(new GLib.Error(
                Gio.IOErrorEnum, Gio.IOErrorEnum.FAILED, e.message)))
    }
}
