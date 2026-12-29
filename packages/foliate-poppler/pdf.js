// PDF files, drawn by Poppler. The application answers the requests to `/pdf/`,
// see `poppler.js` there. A page is an image with a layer of transparent text and
// links above it. The units of the layer are points. When the page is zoomed so far
// that its image would be too large, a second image shows the visible part sharply.

const VISIBLE = 0, BACKGROUND = 1

// pages of which the text is kept
const MAX_PAGES = 12
// Pixels in the image of a page, and in that of a part. A part is as large as the view
// and a margin, whatever the zoom is, so this limits the memory.
const MAX_PIXELS = 6e6
// In the image that is seen while a part is drawn: small, because the part waits for it.
const BASE_PIXELS = 1.5e6
// parts begin and end at multiples of this, to be found in the cache of the helper
const GRID = 128
// wait until the fingers rest
const SETTLE_TIME = 150
// the font size of the text layer, before the words are scaled to their boxes
const FONT_SIZE = 20

const get = async (...path) => {
    const res = await fetch(new URL('/pdf/' + path.join('/'), import.meta.url))
    if (!res.ok) throw new Error(`Failed to get ${path.join('/')}`)
    return res
}

const escapeHTML = str => str.replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`)

const measureText = (() => {
    const context = document.createElement('canvas').getContext('2d')
    context.font = `${FONT_SIZE}px sans-serif`
    return str => context.measureText(str).width
})()

const css = `
html, body {
    margin: 0;
    padding: 0;
    overflow: hidden;
    background: #fff;
}
#images canvas {
    position: absolute;
}
#page {
    inset: 0;
    width: 100%;
    height: 100%;
}
#layer {
    position: absolute;
    top: 0;
    left: 0;
    transform: scale(var(--scale, 1));
    transform-origin: 0 0;
}
#layer span, #layer a {
    position: absolute;
    transform-origin: 0 0;
}
#layer span {
    /* without these, each line break moves the words below it */
    top: 0;
    left: 0;
    color: transparent;
    font: ${FONT_SIZE}px/1 sans-serif;
    white-space: pre;
    cursor: text;
}
#layer span::selection {
    background: rgba(0, 100, 255, .3);
}
[data-error] #layer::before {
    content: '\\26A0';
    font: 48px sans-serif;
    color: #c00;
}`

const makeWord = ([str, x1, y1, x2, y2], plain) => {
    if (plain) return `<span>${escapeHTML(str)}</span>`
    const width = measureText(str.trimEnd())
    const transform = width
        ? `matrix(${(x2 - x1) / width},0,0,${(y2 - y1) / FONT_SIZE},${x1},${y1})` : 'none'
    return `<span style="transform:${transform}">${escapeHTML(str)}</span>`
}

const makeLink = ([href, x1, y1, x2, y2]) => `<a href="${escapeHTML(href)}" style="
    left:${x1}px;top:${y1}px;width:${x2 - x1}px;height:${y2 - y1}px"></a>`

// The locations of annotations depend on this structure, so only the content of
// `#images` may change. The structure has to be the same for searching, where the
// document is not shown and `plain` leaves out the positions.
// The line break at the end is for `search.js`, which fails when the last word is found.
const makeHTML = ({ width, height, lines, links }, plain) => {
    const text = lines.map(words => words.map(word => makeWord(word, plain)).join(''))
    return `<!DOCTYPE html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=${width}, height=${height}">
<style>${css}</style></head><body><div id="images"><canvas id="page" width="0" height="0"></canvas></div><div
    id="layer" style="
    width:${width}px;height:${height}px">${text.join('<br>')
}${links.map(makeLink).join('')}</div>
</body></html>`
}

const getMetadata = ({ xmp, title, author, subject }) => {
    const doc = xmp ? new DOMParser().parseFromString(xmp, 'application/xml') : null
    // in the same place as PDF.js, or the book would lose its data when it finds another
    // identifier
    const entries = Array.from(doc?.getElementsByTagNameNS(
        'http://www.w3.org/1999/02/22-rdf-syntax-ns#', 'Description') ?? [],
    x => Array.from(x.children)).flat()
        .filter(x => x.namespaceURI === 'http://purl.org/dc/elements/1.1/')
    const find = name => entries.findLast(x => x.localName === name)
    const get = name => {
        const el = find(name)
        const items = Array.from(el?.getElementsByTagNameNS('*', 'li') ?? [],
            x => x.textContent.trim()).filter(x => x)
        return items.length > 1 ? items : items[0] ?? (el?.textContent.trim() || null)
    }
    const getString = name => [get(name)].flat()[0]
    return {
        title: getString('title') ?? title,
        author: get('creator') ?? author,
        contributor: get('contributor'),
        description: getString('description') ?? subject,
        language: getString('language'),
        publisher: get('publisher'),
        subject: get('subject'),
        identifier: find('identifier')?.textContent.trim() || null,
        source: getString('source'),
        rights: getString('rights'),
    }
}

// The images are not `<img>` elements: WebKit keeps the pixels of those, some megabytes for
// each page, long after the element and its `blob:` address are gone.
const show = (canvas, bitmap) => {
    canvas.width = bitmap.width
    canvas.height = bitmap.height
    // takes the bitmap over, without a copy
    canvas.getContext('bitmaprenderer').transferFromImageBitmap(bitmap)
}
// do not wait for the garbage collector
const clear = canvas => {
    canvas.getContext('bitmaprenderer').transferFromImageBitmap(null)
    canvas.width = canvas.height = 0
}

// draws the pages that are in the document, and cancels those that are not any more
class Renderer {
    #views = new Set()
    #timeout
    #isUrgent = false
    #lastKey = 0
    constructor(total) {
        this.total = total
        for (const type of ['resize', 'scroll'])
            globalThis.visualViewport.addEventListener(type, this.settle)
    }
    destroy() {
        clearTimeout(this.#timeout)
        for (const type of ['resize', 'scroll'])
            globalThis.visualViewport.removeEventListener(type, this.settle)
        for (const view of this.#views) this.#remove(view)
    }
    // `scale` is in CSS pixels per point
    zoom(view, { doc, scale }) {
        doc.documentElement.style.setProperty('--scale', scale)
        Object.assign(view, { doc, scale })
        this.#views.add(view)
        this.#update(view.drawn ? SETTLE_TIME : 0)
    }
    settle = () => this.#update(SETTLE_TIME)
    #update(time) {
        // scrolling must not delay a page that is still empty
        if (this.#isUrgent) return
        this.#isUrgent = time === 0
        clearTimeout(this.#timeout)
        this.#timeout = setTimeout(() => {
            this.#isUrgent = false
            this.#render()
        }, time)
    }
    #remove(view) {
        this.#views.delete(view)
        this.#cancel(view.page)
        this.#removePart(view)
        clear(view.doc.getElementById('page'))
        view.drawn = null
    }
    #cancel(job) {
        if (job?.key) get('cancel', job.key).catch(() => {})
        if (job) job.key = null
    }
    #render() {
        const views = []
        for (const view of this.#views) {
            const frame = view.doc.defaultView?.frameElement
            if (!frame) this.#remove(view)
            else {
                // one page of a pair is hidden when the window is narrow
                view.visible = frame.parentElement.style.display !== 'none'
                views.push(view)
            }
        }
        if (!views.length) return
        views.sort((a, b) => b.visible - a.visible)
        // `devicePixelRatio` of WebKitGTK contains the zoom of the web view and that of a
        // pinch. The result is an integer, in pixels per 1000 points: it is a part of the URL.
        const getScale = view => Math.ceil(view.scale * devicePixelRatio * 1000)
        const getMaxScale = (view, pixels) =>
            Math.floor(Math.sqrt(pixels / (view.width * view.height)) * 1000)

        const jobs = []
        let isWhole = true
        for (const view of views) {
            const scale = getScale(view), max = getMaxScale(view, MAX_PIXELS)
            if (scale <= max) {
                this.#removePart(view)
                if (view.drawn !== scale) jobs.push(this.#drawPage(view, scale))
                continue
            }
            isWhole = false
            if (!view.drawn) jobs.push(this.#drawPage(view, getMaxScale(view, BASE_PIXELS)))
            if (view.visible) this.#drawPart(view, scale)
            else this.#removePart(view)
        }
        if (jobs.length && isWhole) Promise.all(jobs).then(() => {
            // not when they are scrolled past already
            if (views.every(view => this.#views.has(view)))
                this.#drawAhead(views.map(view => view.index), getScale(views[0]))
        })
    }
    // returns false when the image is not needed any more
    async #load(job, canvas) {
        this.#cancel(job)
        const key = ++this.#lastKey
        job.key = key
        const load = async () => {
            const { view: { index }, scale, clip } = job
            const priority = job.view.visible ? VISIBLE : BACKGROUND
            const res = await get('image', index, scale / 1000, priority, key,
                ...clip ? [clip.join(',')] : [])
            return createImageBitmap(await res.blob())
        }
        try {
            // the helper may have stopped because of another page
            const bitmap = await load().catch(e => {
                if (job.key === key) return load()
                throw e
            })
            if (job.key === key) show(canvas, bitmap)
            else bitmap.close()
        } catch (e) {
            if (job.key === key) {
                job.key = null
                throw e
            }
        }
        if (job.key !== key) return false
        job.key = null
        return true
    }
    async #drawPage(view, scale) {
        const { dataset } = view.doc.documentElement
        view.drawn = scale
        view.page ??= { view }
        view.page.scale = scale
        try {
            if (!await this.#load(view.page, view.doc.getElementById('page'))) return
            dataset.rendered = scale
            delete dataset.error
        } catch (e) {
            console.error(e)
            dataset.error = ''
        }
    }
    // the visible part of a page, in pixels
    #findPart(view, scale) {
        const frame = view.doc.defaultView.frameElement.getBoundingClientRect()
        // The coordinates are those of the visible area, also after a pinch: WebKitGTK does
        // not have a layout viewport of its own, so do not add `visualViewport.offsetLeft`.
        const ratio = scale / 1000 / view.scale
        const width = view.width * scale / 1000, height = view.height * scale / 1000
        const left = Math.max(0, -frame.left * ratio)
        const top = Math.max(0, -frame.top * ratio)
        const right = Math.min(width, (innerWidth - frame.left) * ratio)
        const bottom = Math.min(height, (innerHeight - frame.top) * ratio)
        if (right <= left || bottom <= top) return null
        const addMargin = margin => {
            const dx = (right - left) * margin, dy = (bottom - top) * margin
            const x = Math.max(0, Math.floor((left - dx) / GRID) * GRID)
            const y = Math.max(0, Math.floor((top - dy) / GRID) * GRID)
            const x2 = Math.min(Math.ceil(width), Math.ceil((right + dx) / GRID) * GRID)
            const y2 = Math.min(Math.ceil(height), Math.ceil((bottom + dy) / GRID) * GRID)
            return [x, y, x2 - x, y2 - y]
        }
        const clip = [.25, .1, 0].map(addMargin).find(([, , w, h]) => w * h <= MAX_PIXELS)
        return clip ? { clip, left, top, right, bottom, width, height } : null
    }
    async #drawPart(view, scale) {
        const found = this.#findPart(view, scale)
        if (!found) return
        const { clip, left, top, right, bottom, width, height } = found
        const old = view.part
        if (old?.scale === scale) {
            const [x, y, w, h] = old.clip
            if (x <= left && y <= top && x + w >= right && y + h >= bottom) return
        }
        this.#cancel(old)
        const part = { view, scale, clip }
        view.part = part
        const [x, y, w, h] = clip
        const canvas = view.doc.createElement('canvas')
        Object.assign(canvas.style, {
            left: `${x / width * 100}%`,
            top: `${y / height * 100}%`,
            width: `${w / width * 100}%`,
            height: `${h / height * 100}%`,
        })
        try {
            if (!await this.#load(part, canvas)) return
            // the old part has stayed until now
            this.#removeImages(view)
            view.doc.getElementById('images').append(canvas)
            view.doc.documentElement.dataset.part = scale
        } catch (e) {
            // the page is still there, only not as sharp
            console.warn(e)
        }
    }
    #removeImages(view) {
        for (const canvas of view.doc.querySelectorAll('#images canvas:not(#page)')) {
            clear(canvas)
            canvas.remove()
        }
    }
    #removePart(view) {
        if (!view.part) return
        this.#cancel(view.part)
        view.part = null
        this.#removeImages(view)
        delete view.doc.documentElement.dataset.part
    }
    #drawAhead(shown, scale) {
        const first = Math.min(...shown), last = Math.max(...shown)
        const pages = [last + 1, last + 2, first - 1, first - 2]
            .filter(i => i >= 0 && i < this.total)
        if (pages.length) get('ahead', scale / 1000, pages.join(',')).catch(() => {})
    }
}

export const makePDF = async () => {
    const info = await (await get('info')).json()
    if (info.error) throw new Error(info.error)

    const pages = new Map()
    const getPage = (index, priority) => {
        const load = () => get('page', index, priority).then(res => res.json())
        // The helper may have stopped because of another page. When it fails again, an
        // empty page keeps page turning and searching going.
        const promise = pages.get(index) ?? load().catch(load).catch(e => {
            console.error(e)
            pages.delete(index)
            return { width: 595, height: 842, lines: [], links: [] }
        })
        // put it at the end, and remove those that were not used for the longest time
        pages.delete(index)
        pages.set(index, promise)
        for (const key of pages.keys()) {
            if (pages.size <= MAX_PAGES) break
            pages.delete(key)
        }
        return promise
    }

    const renderer = new Renderer(info.pages)
    const urls = []
    const sections = Array.from({ length: info.pages }, (_, index) => ({
        id: index,
        load: async () => {
            const page = await getPage(index, VISIBLE)
            const html = makeHTML(page)
            const src = URL.createObjectURL(new Blob([html], { type: 'text/html' }))
            // the renderer shows two pages at most, but may still be loading others
            urls.push(src)
            if (urls.length > 16) URL.revokeObjectURL(urls.shift())
            const view = { index, width: page.width, height: page.height }
            return {
                src,
                onZoom: params => renderer.zoom(view, params),
                onMove: renderer.settle,
            }
        },
        // for searching
        createDocument: async () => new DOMParser().parseFromString(
            makeHTML(await getPage(index, BACKGROUND), true), 'text/html'),
        size: 1000,
    }))

    const makeTOCItem = ({ label, href, subitems }) => ({
        label, href, subitems: subitems?.length ? subitems.map(makeTOCItem) : null,
    })
    // `#page=<number>`, and the position in points if there is one: `&top=<y>&left=<x>`
    const getIndex = href => parseInt(/^#page=(\d+)/.exec(href)?.[1]) - 1
    const getAnchor = href => {
        const [, top, left] = /&top=(-?\d+)&left=(-?\d+)/.exec(href) ?? []
        return top == null ? null : doc => ({
            isPosition: true,
            getBoundingClientRect: () => {
                const layer = doc.getElementById('layer')
                const { width } = layer.getBoundingClientRect()
                const scale = width / layer.offsetWidth
                // the top comes from the bottom of the page
                return new DOMRect(left * scale, (layer.offsetHeight - top) * scale, 1, 1)
            },
        })
    }
    return {
        rendition: { layout: 'pre-paginated' },
        metadata: getMetadata(info),
        toc: info.toc.length ? info.toc.map(makeTOCItem) : null,
        sections,
        isExternal: uri => /^\w+:/i.test(uri),
        resolveHref: href => ({ index: getIndex(href), anchor: getAnchor(href) }),
        splitTOCHref: href => [href ? getIndex(href) : null, null],
        getTOCFragment: doc => doc.documentElement,
        getCover: async () => {
            const { width } = await getPage(0, VISIBLE)
            return (await get('image', 0, 512 / width, VISIBLE, 0)).blob()
        },
        destroy: () => {
            renderer.destroy()
            for (const url of urls) URL.revokeObjectURL(url)
        },
    }
}
