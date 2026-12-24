import MarkdownIt, { type Token } from 'markdown-it'
import { parseDocument } from 'yaml'

const md = new MarkdownIt({ html: false, linkify: false, maxNesting: 36 })
const escape = md.utils.escapeHtml
const slug = (s: string) =>
  s
    .normalize('NFC')
    .toLowerCase()
    .trim()
    .replace(/[^\p{L}\p{N}_\s-]/gu, '')
    .replace(/\s+/g, '-')
md.validateLink = (s) => !/^(?:[a-z][\w+.-]*:|\/\/)/i.test(s.trim()) || /^https?:\/\//i.test(s)
md.renderer.rules.table_open = () => '<div class="table"><table>'
md.renderer.rules.table_close = () => '</table></div>\n'
md.renderer.rules.image = (ts, i, _, env) => {
  const src = String(ts[i].attrGet('src') || '')
  const alt = escape(ts[i].content || '이미지')
  if (
    env?.images &&
    Array.isArray(env.refs) &&
    !/^(?:[a-z][\w+.-]*:|\/|\\)/i.test(src) &&
    /\.(png|jpe?g|gif|webp)$/i.test(src)
  ) {
    const id = env.refs.push(src) - 1
    return '<img alt="' + alt + '" loading="lazy" src="viewmei-image:' + id + '">'
  }
  return '<span class="image-alt">[' + alt + ']</span>'
}
function frontmatter(source: string) {
  const raw = source.slice(0, 32768).match(/^---[ \t]*\n([\s\S]*?)\n---[ \t]*(?:\n|$)/)
  if (raw)
    try {
      const doc = parseDocument(raw[1], { schema: 'core', strict: true, logLevel: 'silent' })
      const data = doc.toJS({ maxAliasCount: 0 })
      if (doc.errors.length || !data || typeof data !== 'object' || Array.isArray(data)) throw Error()
      const labels: Record<string, string> = {
        tags: '태그',
        date: '날짜',
        source: '출처',
        duration: '길이',
        author: '작성자',
      }
      const rows = Object.entries(data)
        .map(([k, v]) => {
          const val = Array.isArray(v)
            ? v.join(', ')
            : typeof v === 'object'
              ? JSON.stringify(v)
              : String(v)
          return (
            '<dt>' +
            escape(Object.prototype.hasOwnProperty.call(labels, k) ? labels[k] : k) +
            '</dt><dd>' +
            escape(val) +
            '</dd>'
          )
        })
        .join('')
      const date = typeof data.date === 'string' ? escape(data.date) + '　·　' : ''
      return {
        body: source.slice(raw[0].length),
        meta:
          '<details class="meta"><summary>' +
          date +
          '문서 정보</summary><dl>' +
          rows +
          '</dl></details>',
      }
    } catch {
      /* Preserve malformed front matter as ordinary Markdown. */
    }
  return { body: source, meta: '' }
}
export function render(source: string, images = false) {
  const { body, meta } = frontmatter(source.replace(/^\uFEFF/, '').replace(/\r\n?/g, '\n'))
  const env = { refs: [] as string[], images }
  const tokens = md.parse(body, env)
  const ids = new Set<string>()
  const lastSuffix = new Map<string, number>()
  const headings: { id: string; title: string; level: number }[] = []
  for (let i = 0; i < tokens.length; i++) {
    const t = tokens[i],
      inline = tokens[i + 1],
      text = tokens[i + 2]
    const TokenClass = t.constructor as typeof Token
    if (t.type === 'td_open' && inline?.type === 'inline') {
      const len = inline.content.length
      if (len > 22) t.attrSet('class', 'prose')
      else if (len <= 7 || /^[!-~]{8,16}$/.test(inline.content)) t.attrSet('class', 'short')
    }
    if (t.type === 'heading_open') {
      const title = (inline.children || [])
        .map((c) => c.content)
        .join('')
        .trim()
      const base = slug(title) || 'section'
      let id = base,
        j = lastSuffix.get(base) ?? 1
      while (ids.has(id)) id = base + '-' + j++
      lastSuffix.set(base, j)
      ids.add(id)
      t.attrSet('id', id)
      headings.push({ id, title, level: Number(t.tag[1]) })
    }
    if (t.type === 'blockquote_open') {
      const match =
        inline?.type === 'paragraph_open' &&
        text?.content.match(/^\[!(summary|info|tip|note|warning|important|caution)\][ \t]*([^\n]*)/i)
      if (match) {
        const kind = match[1].toLowerCase()
        t.attrSet('class', 'callout ' + kind)
        const label =
          match[2] ||
          (
            {
              summary: '요약',
              info: '정보',
              tip: '팁',
              note: '참고',
              warning: '주의',
              important: '중요',
              caution: '주의',
            } as any
          )[kind]
        const rest = text.content.slice(match[0].length).trimStart()
        text.children = md.parseInline(rest, env)[0].children
        const strong = new TokenClass('strong_open', 'strong', 1)
        strong.attrSet('class', 'callout-title')
        const title = new TokenClass('text', '', 0)
        title.content = label
        text.children!.unshift(strong, title, new TokenClass('strong_close', 'strong', -1))
      }
    }
    if (t.type === 'list_item_open' && inline?.type === 'paragraph_open' && text?.type === 'inline') {
      const first = text.children?.[0]
      const check = first?.type === 'text' && first.content.match(/^\[([ xX])\]\s+/)
      if (check && first) {
        t.attrSet('class', 'task')
        first.content = first.content.slice(check[0].length)
        const box = new TokenClass('html_inline', '', 0)
        box.content =
          check[1] === ' '
            ? '<input type="checkbox" disabled aria-label="미완료">'
            : '<input type="checkbox" checked disabled aria-label="완료">'
        text.children!.unshift(box)
      }
    }
  }
  let html = md.renderer.render(tokens, md.options, env)
  if (meta) html = html.startsWith('<h1 ') ? html.replace('</h1>', () => '</h1>' + meta) : meta + html
  return { html, headings, refs: env.refs }
}
