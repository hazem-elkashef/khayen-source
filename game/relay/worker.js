// Khayen relay — a dumb WebSocket forwarder, one Durable Object per room code.
// It carries bytes between the players of a room and nothing else: no game logic,
// no storage of messages, no accounts. Not deployed; see README.md.
//
//   wss://<worker>/ws?room=ABCDE
//
// Free-plan notes (Cloudflare docs, Dec 2026):
//   Workers Free: 100,000 requests/day.  Durable Objects exist on the free plan
//   (SQLite backend only): 100,000 requests/day and 13,000 GB-s/day.
//   Incoming WebSocket messages are billed at 20:1 (100 messages = 5 requests),
//   outgoing messages are free. The hibernation API keeps the object from billing
//   wall-clock time while idle.

export class Room {
  constructor(state, env) {
    this.state = state;
    this.env = env;
  }

  async fetch(request) {
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("websocket only", { status: 426 });
    }
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    // Hibernation: the socket survives without keeping the object billed.
    this.state.acceptWebSocket(server);
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(ws, message) {
    for (const peer of this.state.getWebSockets()) {
      if (peer !== ws) {
        try { peer.send(message); } catch (e) { /* peer went away */ }
      }
    }
  }

  webSocketClose(ws, code, reason) {
    try { ws.close(code, reason); } catch (e) {}
  }

  webSocketError(ws, err) {
    try { ws.close(1011, "error"); } catch (e) {}
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname !== "/ws") return new Response("khayen relay", { status: 200 });
    const room = (url.searchParams.get("room") || "").toUpperCase().slice(0, 8);
    if (room.length < 4) return new Response("room code required", { status: 400 });
    const id = env.ROOM.idFromName(room);
    return env.ROOM.get(id).fetch(request);
  },
};
