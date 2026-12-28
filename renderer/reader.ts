const $ = <T extends HTMLElement = HTMLElement>(s: string) => document.querySelector<T>(s)!
const page = $('main'),
  paper = $('article'),
  nav = $('nav'),
  sidebar = $<HTMLButtonElement>('#index')
const finder = $('#finder'),
  input = $<HTMLInputElement>('#finder input'),
  output = $('output')
const refresh = $('#reload'),
  notice = $('#notice')
const widthPicker = $<HTMLSelectElement>('#width')
type Preferences = { width: string; zoom: number }
let savePreference = (_change: Partial<Preferences>) => {}
function applyWidth() {
  const a = remember()
  paper.dataset.width = widthPicker.value
  $('.width-picker span').textContent = widthPicker.selectedOptions[0].text
  restore(a)
}
widthPicker.onchange = () => {
  applyWidth()
  savePreference({ width: widthPicker.value })
}
let zoom = 100,
  heads: HTMLElement[] = [],
  rows: HTMLButtonElement[] = [],
  current = -1
let reload = () => {},
  matches: HTMLElement[] = [],
  hit = -1,
  timer = 0,
  composing = false,
  frame = 0
const topOf = (el: Element) => el.getBoundingClientRect().top - page.getBoundingClientRect().top
function visible<T extends Element>(els: T[], y = 35) {
  let lo = 0,
    hi = els.length
  while (lo < hi) {
    const i = (lo + hi) >> 1
    if (topOf(els[i]) <= y) lo = i + 1
    else hi = i
  }
  return lo - 1
}
function update() {
  frame = 0
  const i = Math.max(0, visible(heads, 50))
  if (i === current) return
  rows[current]?.removeAttribute('aria-current')
  current = i
  const row = rows[i]
  if (row) {
    row.setAttribute('aria-current', 'location')
    if (
      row.offsetTop < nav.scrollTop ||
      row.offsetTop + row.offsetHeight > nav.scrollTop + nav.clientHeight
    )
      nav.scrollTop = row.offsetTop - 60
  }
  $('#current').textContent = heads[Math.max(i, 0)]?.innerText || ''
}
function remember() {
  const children = Array.from(paper.children)
  const i = Math.max(0, visible(children, 2)),
    el = children[i]
  const h = heads[visible(heads, 2)]
  return {
    start: page.scrollTop < 2,
    i,
    title: h?.id,
    key: el?.textContent?.slice(0, 80),
    offset: el ? topOf(el) : 0,
    x: el?.scrollLeft || 0,
  }
}
function restore(a: ReturnType<typeof remember>) {
  const els = Array.from(paper.children)
  const same =
    els[a.i]?.textContent?.slice(0, 80) === a.key
      ? els[a.i]
      : els.find((e) => e.textContent?.slice(0, 80) === a.key)
  const el = same || heads.find((h) => h.id === a.title) || els[Math.min(a.i, els.length - 1)]
  if (!el || a.start) page.scrollTop = 0
  else {
    page.scrollTop += topOf(el) - (same ? a.offset : 16)
    el.scrollLeft = a.x
  }
  current = -2
  update()
}
function outline(open: boolean) {
  const a = remember()
  if (open && !rows.length) {
    const frag = document.createDocumentFragment()
    const min = Math.min(2, ...heads.slice(0, 100).map((h) => +h.tagName[1]))
    rows = heads.map((h) => {
      const b = document.createElement('button')
      b.textContent = h.textContent
      b.style.paddingLeft = 9 + Math.max(0, +h.tagName[1] - min) * 13 + 'px'
      b.onclick = () => {
        if (innerWidth <= 720) outline(false)
        page.scrollTop = h === paper.firstElementChild ? 0 : page.scrollTop + topOf(h) - 22
        page.focus({ preventScroll: true })
      }
      frag.append(b)
      return b
    })
    nav.append(frag)
  }
  nav.hidden = !open
  sidebar.setAttribute('aria-expanded', String(open))
  restore(a)
}
function scale(z: number, save = true) {
  const a = remember()
  zoom = Math.min(200, Math.max(80, z))
  paper.style.setProperty('--size', (16 * zoom) / 100 + 'px')
  $('#reset').textContent = zoom + '%'
  $<HTMLButtonElement>('#minus').disabled = zoom === 80
  $<HTMLButtonElement>('#plus').disabled = zoom === 200
  restore(a)
  if (save) savePreference({ zoom })
}
function restorePreferences({ width, zoom }: Partial<Preferences>) {
  if (width && Array.from(widthPicker.options).some((option) => option.value === width)) {
    widthPicker.value = width
    applyWidth()
  }
  if (typeof zoom === 'number' && zoom >= 80 && zoom <= 200 && zoom % 10 === 0)
    scale(zoom, false)
}
function move(step: number) {
  if (timer) {
    search(false)
  }
  if (!matches.length) return
  matches[hit]?.classList.remove('active')
  hit = hit < 0 ? (step > 0 ? 0 : matches.length - 1) : (hit + step + matches.length) % matches.length
  const el = matches[hit]
  el.classList.add('active')
  const details = el.closest('details')
  if (details) details.open = true
  page.scrollTop += topOf(el) - page.clientHeight * 0.35
  const box = el.closest('.table,pre')
  if (box)
    box.scrollLeft +=
      el.getBoundingClientRect().left - box.getBoundingClientRect().left - box.clientWidth * 0.35
  output.textContent = hit + 1 + ' / ' + matches.length
}
function search(jump = true) {
  clearTimeout(timer)
  timer = 0
  if (matches.length) {
    for (const el of matches) el.replaceWith(el.textContent || '')
    paper.normalize()
  }
  matches = []
  hit = -1
  const q = input.value.trim()
  if (q) {
    const pattern = new RegExp(q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'giu')
    const w = document.createTreeWalker(paper, NodeFilter.SHOW_TEXT)
    const nodes: Text[] = []
    while (w.nextNode()) nodes.push(w.currentNode as Text)
    for (const node of nodes) {
      const text = node.data
      let offset = 0,
        frag: DocumentFragment | undefined
      for (const m of text.matchAll(pattern)) {
        frag ??= document.createDocumentFragment()
        const mark = document.createElement('mark')
        mark.textContent = m[0]
        frag.append(text.slice(offset, m.index), mark)
        offset = m.index! + m[0].length
        matches.push(mark)
      }
      if (frag) {
        frag.append(text.slice(offset))
        node.replaceWith(frag)
      }
    }
  }
  output.textContent = q ? '0 / ' + matches.length : ''
  if (jump) move(1)
}
function find(open: boolean) {
  finder.hidden = !open
  if (open) {
    if (innerWidth <= 720 && !nav.hidden) outline(false)
    input.focus()
    input.select()
  } else {
    input.value = ''
    search()
    page.focus()
  }
}
function message(text = '', pending = false) {
  notice.hidden = !text
  $('#notice span').textContent = text
  $('#later').hidden = !pending
  refresh.classList.toggle('pending', pending)
  refresh.title = pending ? '새 버전 있음' : '새로고침 (⌘R)'
  refresh.setAttribute('aria-label', refresh.title)
}
function display(html: string, reset = false) {
  const a = remember()
  if (reset) {
    a.start = true
    find(false)
    outline(false)
  }
  const expanded = $<HTMLDetailsElement>('article details')?.open
  paper.innerHTML = html
  if (expanded && !reset && $('article details')) $<HTMLDetailsElement>('article details').open = true
  heads = Array.from(paper.querySelectorAll('h1,h2,h3,h4,h5,h6'))
  for (const row of rows) row.remove()
  rows = []
  matches = []
  sidebar.disabled = !heads.length
  if (!nav.hidden) outline(!!heads.length)
  if (!finder.hidden) search(false)
  restore(a)
  message()
}
const actions: Record<string, () => void> = {
  index: () => outline(nav.hidden && !sidebar.disabled),
  minus: () => scale(zoom - 10),
  reset: () => scale(100),
  plus: () => scale(zoom + 10),
  find: () => find(finder.hidden),
  focusFind: () => find(true),
  close: () => find(false),
  prev: () => move(-1),
  next: () => move(1),
  reload: () => reload(),
  refresh: () => reload(),
  later: () => {
    notice.hidden = true
  },
}
for (const [id, run] of Object.entries(actions)) if ($('#' + id)) $('#' + id).onclick = run
page.onscroll = () => {
  if (!frame) frame = requestAnimationFrame(update)
}
page.addEventListener('click', (e) => {
  const a = (e.target as Element).closest('a')
  if (!nav.hidden && innerWidth <= 720) outline(false)
  if (!a) return
  e.preventDefault()
  const href = a.getAttribute('href') || ''
  if (href.startsWith('#')) {
    try {
      heads.find((h) => h.id === decodeURIComponent(href.slice(1)).normalize('NFC'))?.scrollIntoView()
    } catch {}
  } else if (/^https?:\/\//i.test(href)) reader.link(href)
})
input.oninput = () => {
  clearTimeout(timer)
  if (!composing) timer = window.setTimeout(() => search(), 80)
}
input.addEventListener('compositionstart', () => {
  composing = true
  clearTimeout(timer)
})
input.addEventListener('compositionend', () => {
  composing = false
  search()
})
document.addEventListener('keydown', (e) => {
  if (e.isComposing || composing) return
  let action = ''
  if (e.key === 'Escape') {
    if (!finder.hidden) action = 'close'
    else if (!nav.hidden) action = 'index'
  } else if (e.key === 'Enter' && e.target === input) action = e.shiftKey ? 'prev' : 'next'
  else if (e.metaKey || e.ctrlKey)
    action = (
      {
        f: 'focusFind',
        g: e.shiftKey ? 'prev' : 'next',
        '+': 'plus',
        '=': 'plus',
        '-': 'minus',
        '0': 'reset',
        r: 'reload',
        s: e.altKey ? 'index' : '',
      } as any
    )[e.key.toLowerCase()]
  if (action) {
    e.preventDefault()
    actions[action]()
  }
})
export const reader = {
  display,
  message,
  restorePreferences,
  onPreferenceChange: (fn: typeof savePreference) => {
    savePreference = fn
  },
  action: (key: string) => actions[key]?.(),
  onReload: (fn: () => void) => {
    reload = fn
  },
  link: (_url: string) => {},
}
