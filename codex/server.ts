import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js'
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js'
import { OpenAIUiToolMetadataSchema, OpenAIFileEntrypointInputSchema } from '@openai/mcp-extensions'
const server = new McpServer({ name: 'viewmei', version: '0.1.1' })
const resourceUri = 'ui://viewmei/reader.html',
  mimeType = 'text/html;profile=mcp-app'
server.registerResource('ViewMei', resourceUri, { mimeType }, async () => ({
  contents: [
    {
      uri: resourceUri,
      mimeType,
      text: readFileSync(join(__dirname, 'panel.html'), 'utf8'),
      _meta: { ui: { csp: { connectDomains: [], resourceDomains: [] } } },
    },
  ],
}))
server.registerTool(
  'viewmei_read',
  {
    title: 'ViewMei',
    description: '선택한 Markdown 문서를 읽기 전용으로 표시합니다.',
    inputSchema: OpenAIFileEntrypointInputSchema.shape,
    annotations: { readOnlyHint: true, destructiveHint: false, openWorldHint: false },
    _meta: {
      ui: { resourceUri, visibility: ['app'] },
      'openai/ui': OpenAIUiToolMetadataSchema.parse({
        entrypoints: [{ type: 'file', extensions: ['.md', '.markdown'] }],
      }),
    },
  },
  async () => ({ content: [] }),
)
server.connect(new StdioServerTransport()).catch(() => {
  process.exitCode = 1
})
