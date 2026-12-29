// Brasil City RP - servidor WebSocket experimental para sincronização de posição.
// Requer Node.js 20+ e dependência "ws". Não armazena dados pessoais.
const http = require('node:http');
const { WebSocketServer, WebSocket } = require('ws');
const PORT = Number(process.env.PORT || 9080);
const server = http.createServer((req, res) => {
  if (req.url === '/health' || req.url === '/') {
    res.writeHead(200, { 'content-type': 'text/plain; charset=utf-8' });
    res.end('Brasil City RP multiplayer server online\n');
    return;
  }
  res.writeHead(404, { 'content-type': 'text/plain; charset=utf-8' });
  res.end('Not found\n');
});
const wss = new WebSocketServer({ server });
const players = new Map();
let nextId = 1;

function send(ws, payload) {
  if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(payload));
}
function snapshot() {
  const result = {};
  for (const [id, p] of players) result[id] = p;
  return result;
}
function broadcast() {
  const payload = { type: 'players', players: snapshot() };
  for (const client of wss.clients) send(client, payload);
}

wss.on('connection', (ws) => {
  const id = String(nextId++);
  players.set(id, { name: 'Visitante', x: 0, y: 0.2, z: 25, r: 0, driving: false });
  send(ws, { type: 'welcome', id });
  broadcast();

  ws.on('message', (raw) => {
    let msg;
    try { msg = JSON.parse(raw.toString()); } catch { return; }
    const current = players.get(id);
    if (!current || !msg || typeof msg !== 'object') return;
    if (msg.type === 'join') {
      const name = String(msg.name || 'Visitante').slice(0, 18).replace(/[<>]/g, '');
      current.name = name || 'Visitante';
      broadcast();
    }
    if (msg.type === 'state') {
      for (const key of ['x', 'y', 'z', 'r']) {
        const value = Number(msg[key]);
        if (!Number.isFinite(value) || Math.abs(value) > 10000) return;
        current[key] = value;
      }
      current.driving = Boolean(msg.driving);
      broadcast();
    }
  });
  ws.on('close', () => { players.delete(id); broadcast(); });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`Brasil City RP multiplayer ouvindo na porta ${PORT}`);
});
