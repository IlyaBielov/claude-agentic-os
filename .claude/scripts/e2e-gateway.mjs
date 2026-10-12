// e2e-gateway.mjs — one local host for the company e2e suite's API client.
//
// Their client (utils/clients/http/…) calls `${API_URL}/api/...` AND `${API_URL}/api/v2/...`, because on a
// deployed env one host routes both. Locally they are two processes: the legacy BE (v1, :3000) and the
// monorepo gateway (v2, :3001). This splits by path and nothing else — no state, no auth, no rewriting —
// so every ticket's run shares it safely. Started on demand by e2e.sh (ensure_gateway); stop: fuser -k 3005/tcp.
import http from 'node:http';

const port = Number(process.env.E2E_GATEWAY_PORT ?? 3005);
const v1 = Number(process.env.ISTL_BE_PORT ?? 3000);
const v2 = Number(process.env.ISTL_MONO_PORT ?? 3001);

http
  .createServer((req, res) => {
    const target = req.url?.startsWith('/api/v2') ? v2 : v1;
    const upstream = http.request(
      { host: '127.0.0.1', port: target, path: req.url, method: req.method, headers: { ...req.headers, host: `127.0.0.1:${target}` } },
      (up) => {
        res.writeHead(up.statusCode ?? 502, up.headers);
        up.pipe(res);
      },
    );
    upstream.on('error', (err) => {
      if (!res.headersSent) res.writeHead(502, { 'content-type': 'text/plain' });
      res.end(`e2e-gateway: :${target} ${err.code ?? err.message}`);
    });
    req.pipe(upstream);
  })
  .listen(port, '127.0.0.1', () => console.log(`e2e-gateway :${port} → /api/v2 :${v2} · /api :${v1}`));
