import { existsSync, readdirSync } from 'node:fs'
import { build } from 'esbuild'
import {
  readFileSync as read,
  writeFileSync as write,
  mkdirSync as mkdir,
  copyFileSync as copy,
} from 'node:fs'
const dir = 'build/marketplace/plugins/viewmei'
for (const path of [dir + '/.codex-plugin', 'build/marketplace/.agents/plugins'])
  mkdir(path, { recursive: true })
const json = (path, data) => write(path, JSON.stringify(data, null, 2))
const nativePackages = new Set()
const bundle = async (entry, opts = {}) => {
  const { outputFiles, metafile } = await build({
    entryPoints: [entry],
    bundle: true,
    minify: true,
    target: 'safari17',
    write: false,
    metafile: true,
    legalComments: 'inline',
    ...opts,
  })
  if (entry.startsWith('renderer/')) {
    for (const output of Object.values(metafile.outputs)) {
      for (const path of Object.keys(output.inputs)) {
        const pkg = path.match(/^(.*node_modules\/(?:@[^/]+\/)?[^/]+)\//)
        if (pkg) nativePackages.add(pkg[1])
      }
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
const notices = [...nativePackages].sort().map((dir) => {
  const { name, version } = JSON.parse(read(dir + '/package.json', 'utf8'))
  const files = readdirSync(dir).filter((f) => /^(licen[sc]e|notice)\b/i.test(f))
  if (!files.length) throw new Error('Missing license for ' + name)
  return [name + ' ' + version, ...files.map((f) => read(dir + '/' + f, 'utf8').trim())].join('\n\n')
})
write('build/ThirdPartyNotices.txt', notices.join('\n\n------------------------------\n\n') + '\n')
write(dir + '/panel.html', html(await bundle('codex/panel.ts'), false))
write(
  dir + '/server.cjs',
  await bundle('codex/server.ts', { platform: 'node', format: 'cjs', target: 'node22' }),
)
copy('codex/plugin.json', dir + '/.codex-plugin/plugin.json')
json(dir + '/.mcp.json', {
  mcpServers: {
    viewmei: {
      command: existsSync('/opt/homebrew/opt/node@24/bin/node')
        ? '/opt/homebrew/opt/node@24/bin/node'
        : process.execPath,
      args: ['./server.cjs'],
      cwd: '.',
    },
  },
})
json('build/marketplace/.agents/plugins/marketplace.json', {
  name: 'viewmei-local',
  interface: { displayName: 'ViewMei Local' },
  plugins: [
    {
      name: 'viewmei',
      source: { source: 'local', path: './plugins/viewmei' },
      policy: { installation: 'AVAILABLE', authentication: 'ON_INSTALL' },
      category: 'Productivity',
    },
  ],
})
