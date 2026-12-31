import { App } from '@modelcontextprotocol/ext-apps'
import { OpenAIExtensions, OpenAIFileEntrypointInputSchema } from '@openai/mcp-extensions/app'
import { render } from '../renderer/core'
import { reader } from '../renderer/reader'
import icon from '../docs/images/viewmei.png'
import { version } from './plugin.json'

const logo = new Image(26, 26)
logo.src = icon
logo.alt = 'ViewMei'
logo.title = 'ViewMei'
logo.className = 'viewmei-icon'
document.querySelector('header')!.prepend(logo)

const app = new App({ name: 'ViewMei', version }, {}, { autoResize: false })
const ext = new OpenAIExtensions(app)
function restorePreferences() {
  try {
    reader.restorePreferences({
      width: localStorage.getItem('viewmei.width') ?? undefined,
      zoom: Number(localStorage.getItem('viewmei.zoom')),
    })
  } catch {
    // A sandboxed host may only allow in-memory settings.
  }
}
reader.onPreferenceChange((change) => {
  try {
    for (const [key, value] of Object.entries(change))
      localStorage.setItem('viewmei.' + key, String(value))
  } catch {
    // Keep the current panel usable even when storage is disabled.
  }
})
let uri = '',
  generation = 0,
  updates = 0
let unsubscribe = async () => {}
const changed = () => reader.message('파일이 변경되었습니다.', true)
async function read(reset = false) {
  if (!uri) return
  const job = ++generation,
    before = updates
  try {
    const res = ext.resources
      ? await ext.resources.read({ uri, representation: 'text' })
      : await app.readServerResource({ uri })
    if (job !== generation) return
    const value = res.contents[0]
    if (!value) throw Error()
    const source =
      'text' in value
        ? value.text
        : new TextDecoder('utf-8', { fatal: true }).decode(
            Uint8Array.from(atob(String(value.blob)), (c) => c.charCodeAt(0)),
          )
    if (source.length > 20 * 1024 * 1024 || new TextEncoder().encode(source).length > 20 * 1024 * 1024) {
      reader.message('20MB 이하의 문서를 열어 주세요.')
      return
    }
    reader.display(render(source).html, reset)
    if (updates !== before) changed()
  } catch {
    if (job === generation)
      reader.message('문서를 읽을 수 없습니다. 파일 크기와 접근 권한을 확인하세요.')
  }
}
app.ontoolinput = ({ arguments: args }) => {
  const result = OpenAIFileEntrypointInputSchema.safeParse(args)
  if (!result.success) {
    reader.message('Codex에서 마크다운 파일을 선택하세요.')
    return
  }
  const file = result.data.file
  if (uri === file.resourceUri) {
    updates++
    changed()
    return
  }
  void unsubscribe()
  uri = file.resourceUri
  document.title = file.name
  restorePreferences()
  reader.display('<p>문서를 여는 중…</p>', true)
  const api = ext.resources
  const target = uri
  const manual = () => {
    const button = document.querySelector('#reload')!
    button.setAttribute('title', '자동 감지를 사용할 수 없습니다. 직접 새로고침하세요.')
    button.setAttribute('aria-label', '수동 새로고침')
  }
  if (api) {
    const remove = api.addUpdateHandler(({ params }) => {
      if (uri === target && params.uri === uri) {
        updates++
        changed()
      }
    })
    const subscription = api.subscribe({ uri }).then(
      () => true,
      () => false,
    )
    unsubscribe = async () => {
      remove()
      if (await subscription) await api.unsubscribe({ uri: target }).catch(() => {})
    }
    void subscription.then((ok) => {
      if (!ok && target === uri) manual()
    })
  } else {
    manual()
    unsubscribe = async () => {}
  }
  void read(true)
}
reader.onReload(() => void read())
reader.link = (url) => {
  void app.openLink({ url }).catch(() => reader.message('링크를 열 수 없습니다.'))
}
app.onteardown = async () => {
  generation++
  await unsubscribe()
  return {}
}
reader.display('<p>열려는 문서를 기다리고 있습니다.</p>')
app.connect().catch(() => reader.message('Codex 연결을 확인한 뒤 문서를 다시 여세요.'))
