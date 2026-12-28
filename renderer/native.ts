import { reader } from './reader'
const send = (msg: unknown) => (window as any).webkit.messageHandlers.viewer.postMessage(msg)
reader.onPreferenceChange(send)
reader.onReload(() => send('reload'))
reader.link = (url) => send(url)
;(window as any).reader = reader
send('ready')
