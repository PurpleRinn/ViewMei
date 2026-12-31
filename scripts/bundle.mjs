import { readdirSync } from 'node:fs'
import { build } from 'esbuild'
import {
  readFileSync as read,
  writeFileSync as write,
  mkdirSync as mkdir,
  copyFileSync as copy,
} from 'node:fs'
const dir = 'build/codex-plugin/plugins/viewmei'
for (const path of [dir + '/.codex-plugin', dir + '/assets', 'build/codex-plugin/.agents/plugins'])
  mkdir(path, { recursive: true })
const json = (path, data) => write(path, JSON.stringify(data, null, 2))
const nativePackages = new Set()
const pluginPackages = new Set()
const bundle = async (entry, opts = {}) => {
  const { outputFiles, metafile } = await build({
    entryPoints: [entry],
    bundle: true,
    loader: { '.png': 'dataurl' },
    minify: true,
    target: 'safari17',
    write: false,
    metafile: true,
    legalComments: 'inline',
    ...opts,
  })
  const packages = entry.startsWith('renderer/') ? nativePackages : pluginPackages
  for (const output of Object.values(metafile.outputs)) {
    for (const path of Object.keys(output.inputs)) {
      const pkg = path.match(/^(.*node_modules\/(?:@[^/]+\/)?[^/]+)\//)
      if (pkg) packages.add(pkg[1])
    }
  }
  return outputFiles[0].text
}
const css = read('renderer/document.css', 'utf8'),
  shell = read('renderer/shell.html', 'utf8')
const html = (js, secure) => `<!doctype html><html lang="ko"><head><meta charset="utf-8">
${secure ? `<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; style-src 'unsafe-inline'; script-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">` : ''}
<meta name="viewport" content="width=device-width,initial-scale=1"><title>ViewMei</title>
<style>${css}\n${read('renderer/reader.css', 'utf8')}</style></head><body>${shell}
<script>${js.replace(/<\/script/gi, '<\\/script')}</script></body></html>`
write('build/core.js', await bundle('renderer/core.ts', { globalName: 'ViewMei' }))
write('build/reader.html', html(await bundle('renderer/native.ts'), true))
const notices = (packages) =>
  [...packages]
    .sort()
    .map((dir) => {
      const { name, version } = JSON.parse(read(dir + '/package.json', 'utf8'))
      const files = readdirSync(dir).filter((f) => /^(licen[sc]e|notice)\b/i.test(f))
      if (!files.length) throw new Error('Missing license for ' + name)
      return [name + ' ' + version, ...files.map((f) => read(dir + '/' + f, 'utf8').trim())].join(
        '\n\n',
      )
    })
    .join('\n\n------------------------------\n\n') + '\n'
write('build/ThirdPartyNotices.txt', notices(nativePackages))
write(dir + '/panel.html', html(await bundle('codex/panel.ts'), false))
write(
  dir + '/server.cjs',
  await bundle('codex/server.ts', { platform: 'node', format: 'cjs', target: 'node22' }),
)
write(dir + '/ThirdPartyNotices.txt', notices(pluginPackages))
copy('codex/plugin.json', dir + '/.codex-plugin/plugin.json')
copy('docs/images/viewmei.png', dir + '/assets/viewmei.png')
json(dir + '/.mcp.json', {
  mcpServers: {
    viewmei: {
      command: 'node',
      args: ['./server.cjs'],
      cwd: '.',
    },
  },
})
json('build/codex-plugin/.agents/plugins/marketplace.json', {
  name: 'viewmei',
  interface: { displayName: 'ViewMei' },
  plugins: [
    {
      name: 'viewmei',
      source: { source: 'local', path: './plugins/viewmei' },
      policy: { installation: 'AVAILABLE', authentication: 'ON_INSTALL' },
      category: 'Productivity',
    },
  ],
})
