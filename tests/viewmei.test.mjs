import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { resolve } from 'node:path'
import vm from 'node:vm'
import { Client } from '@modelcontextprotocol/sdk/client/index.js'
import { StdioClientTransport } from '@modelcontextprotocol/sdk/client/stdio.js'
const ctx = vm.createContext({})
vm.runInContext(readFileSync('build/core.js', 'utf8'), ctx)
const { render } = ctx.ViewMei
test('Korean, front matter, callouts, tables, syntax and tasks', () => {
  const { html, headings } = render(readFileSync('fixtures/reading.md', 'utf8'))
  assert.equal(headings.length, 5)
  assert.match(html, /^<h1.*ViewMei 읽기 테스트<\/h1><details/)
  assert.match(html, /<dt>태그<\/dt><dd>한글, 표, Markdown/)
  assert.match(html, /callout-title">문서 한눈에 보기/)
  assert.match(html, /<table>/)
  assert.match(html, /class="prose"/)
  assert.match(html, /<td class="short">VARCHAR\(80\)<\/td>/)
  assert.equal(html.match(/type="checkbox"/g).length, 3)
  assert.equal(html.match(/checked disabled/g).length, 1)
  assert.match(html, /language-sql/)
})
test('no raw HTML or remote images, no executable links', () => {
  const { html } = render(
    '<script>boom()</script>\n\n![](https://example.org/a.png)\n\n[x](javascript:boom)\n\n[개발](https://example.org)',
  )
  assert.doesNotMatch(html, /<script|<img|href="javascript:/i)
  assert.match(html, /href="https:/)
  assert.equal(render('![a](abc.png)', true).refs[0], 'abc.png')
})
test('repeated headings, code and malformed metadata', () => {
  const r = render('---\nbad: [\n---\n# 제목\n# 제목\n```\n# 제목\n```')
  assert.match(r.html, /bad:/)
  assert.equal(r.headings.at(-1).id, '제목-1')
  assert.doesNotMatch(r.html, /details/)
})
test('large DB fixture', () => {
  const r = render(
    Array.from({ length: 1000 }, (_, i) => '## 테이블 ' + i).join('\n') +
      '\n\n|ID|값|\n|---|---|\n' +
      '|1|내용|\n'.repeat(10000),
  )
  assert.equal(r.headings.length, 1000)
  assert.equal(r.html.match(/<tr>/g).length, 10001)
})
const marketplace = resolve('build/codex-plugin')
const plugin = process.env.VIEWMEI_PLUGIN || resolve(marketplace, 'plugins/viewmei')
const icon = readFileSync('docs/images/viewmei.png')
const iconURL = 'data:image/png;base64,' + icon.toString('base64')
test('Codex list and composer icons are bundled for both themes', () => {
  const manifest = JSON.parse(readFileSync(plugin + '/.codex-plugin/plugin.json', 'utf8'))
  for (const key of ['logo', 'logoDark', 'composerIcon', 'composerIconDark']) {
    const path = manifest.interface[key]
    assert.equal(path, './assets/viewmei.png')
    assert.deepEqual(readFileSync(resolve(plugin, path)), icon)
  }
})
test('Mac settings and README offer the same Codex install commands', () => {
  const readme = readFileSync('README.md', 'utf8')
  const settings = readFileSync('macOS/StartView.swift', 'utf8')
  const commands = readme.split('### GitHub에서 설치')[1].split('```sh\n')[1].split('\n```')[0]
  assert.deepEqual(
    settings.split('\n').map(line => line.trim()).filter(line => line.startsWith('codex plugin ')),
    commands.split('\n'),
  )
})
test('marketplace and portable runtime', () => {
  const load = (path) => JSON.parse(readFileSync(path, 'utf8'))
  const catalog = load(marketplace + '/.agents/plugins/marketplace.json')
  assert.equal(catalog.name, 'viewmei')
  assert.deepEqual(catalog.plugins[0].source, { source: 'local', path: './plugins/viewmei' })
  const manifest = load(plugin + '/.codex-plugin/plugin.json')
  assert.equal(manifest.name, catalog.plugins[0].name)
  assert.equal(manifest.version, load('codex/plugin.json').version)
  assert.equal(manifest.mcpServers, './.mcp.json')
  const licenses = readFileSync(plugin + '/ThirdPartyNotices.txt', 'utf8')
  assert.match(licenses, /@openai\/mcp-extensions /)
  assert.match(licenses, /@modelcontextprotocol\/sdk /)
})
test('MCP stdio file entrypoint and packaged UI', async () => {
  const client = new Client({ name: 'viewmei-test', version: '1' })
  const { command, args, cwd } = JSON.parse(readFileSync(plugin + '/.mcp.json', 'utf8')).mcpServers.viewmei
  assert.deepEqual({ command, args, cwd }, { command: 'node', args: ['./server.cjs'], cwd: '.' })
  const transport = new StdioClientTransport({ command, args, cwd: resolve(plugin, cwd) })
  try {
    await client.connect(transport)
    assert.equal(client.getServerVersion().icons[0].src, iconURL)
    const { resources } = await client.listResources()
    assert.equal(resources[0].icons[0].src, iconURL)
    const {
      tools: [tool],
    } = await client.listTools()
    assert.equal(tool.name, 'viewmei_read')
    assert.deepEqual(tool._meta['openai/ui'].entrypoints, [
      { type: 'file', extensions: ['.md', '.markdown'] },
    ])
    const {
      contents: [panel],
    } = await client.readResource({ uri: tool._meta.ui.resourceUri })
    assert.match(panel.mimeType, /profile=mcp-app/)
    assert.match(panel.text, /문서에서 찾기/)
    assert.ok(panel.text.includes(iconURL))
    const result = await client.callTool({
      name: tool.name,
      arguments: { file: { name: 'sample.md', resourceUri: 'codex-resource://test/1' } },
    })
    assert.deepEqual(result.content, [])
  } finally {
    await client.close()
  }
})
test('duplicate titles keep unique destinations', () => {
  const ids = render('## 회원\n## 회원-1\n' + '## 회원\n'.repeat(1000)).headings.map((h) => h.id)
  assert.equal(new Set(ids).size, 1002)
  assert.equal(ids.at(-1), '회원-1001')
})
