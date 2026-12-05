// Stand-in servers for testing pi's web tools without network:
//  :8001  Anthropic Messages model. Its first reply calls the tool named in the prompt ("TOOL=<name>
//         ARGS=<json>"); once the request carries the tool result, it replies with that result as text.
//  :8002  a web page, and a SearXNG-style /search?format=json endpoint.
const http = require('http');
const sse = (res, events) => {
  res.writeHead(200, { 'content-type': 'text/event-stream' });
  for (const [t, d] of events) res.write(`event: ${t}\ndata: ${JSON.stringify({ type: t, ...d })}\n\n`);
  res.end();
};
const start = { message: { id: 'm', type: 'message', role: 'assistant', model: 'm1', content: [], stop_reason: null, usage: { input_tokens: 1, output_tokens: 0 } } };
http.createServer((req, res) => {
  let body = ''; req.on('data', c => body += c); req.on('end', () => {
    const msg = JSON.parse(body);
    const last = msg.messages[msg.messages.length - 1];
    const result = Array.isArray(last.content) && last.content.find(b => b.type === 'tool_result');
    if (result) {
      const text = typeof result.content === 'string' ? result.content : result.content.map(b => b.text || '').join('');
      return sse(res, [['message_start', start],
        ['content_block_start', { index: 0, content_block: { type: 'text', text: '' } }],
        ['content_block_delta', { index: 0, delta: { type: 'text_delta', text: 'TOOL RESULT: ' + text } }],
        ['content_block_stop', { index: 0 }],
        ['message_delta', { delta: { stop_reason: 'end_turn' }, usage: { output_tokens: 3 } }], ['message_stop', {}]]);
    }
    const prompt = JSON.stringify(last.content);
    const tool = /TOOL=(\w+)/.exec(prompt)[1];
    const args = JSON.parse(/ARGS=(\{.*?\})/.exec(prompt.replace(/\\"/g, '"'))[1]);
    sse(res, [['message_start', start],
      ['content_block_start', { index: 0, content_block: { type: 'tool_use', id: 'toolu_1', name: tool, input: {} } }],
      ['content_block_delta', { index: 0, delta: { type: 'input_json_delta', partial_json: JSON.stringify(args) } }],
      ['content_block_stop', { index: 0 }],
      ['message_delta', { delta: { stop_reason: 'tool_use' }, usage: { output_tokens: 3 } }], ['message_stop', {}]]);
  });
}).listen(8001, '127.0.0.1');
http.createServer((req, res) => {
  if (req.url.startsWith('/search')) {
    res.writeHead(200, { 'content-type': 'application/json' });
    return res.end(JSON.stringify({ query: 'q', results: [{ title: 'Fake Result Title', url: 'http://example.test/r', content: 'fake snippet', engine: 'fake' }] }));
  }
  res.writeHead(200, { 'content-type': 'text/html' });
  res.end('<html><head><title>Fixture page</title></head><body><article><h1>Fixture heading</h1><p>' +
    'The quick brown fox jumps over the lazy dog. '.repeat(20) + '</p></article></body></html>');
}).listen(8002, '127.0.0.1');
