// Stand-in Anthropic Messages server for tests: streams one fixed text reply to any POST /v1/messages.
require('http').createServer((req, res) => {
  let body = ''; req.on('data', c => body += c); req.on('end', () => {
    if (!req.url.includes('/messages')) { res.writeHead(404); return res.end(); }
    res.writeHead(200, { 'content-type': 'text/event-stream' });
    const ev = (t, d) => res.write(`event: ${t}\ndata: ${JSON.stringify({ type: t, ...d })}\n\n`);
    ev('message_start', { message: { id: 'm', type: 'message', role: 'assistant', model: 'm1', content: [], stop_reason: null, usage: { input_tokens: 1, output_tokens: 0 } } });
    ev('content_block_start', { index: 0, content_block: { type: 'text', text: '' } });
    ev('content_block_delta', { index: 0, delta: { type: 'text_delta', text: 'PONG-FROM-FAKE' } });
    ev('content_block_stop', { index: 0 });
    ev('message_delta', { delta: { stop_reason: 'end_turn' }, usage: { output_tokens: 3 } });
    ev('message_stop', {});
    res.end();
  });
}).listen(8001, '127.0.0.1');
