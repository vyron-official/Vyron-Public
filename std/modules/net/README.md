# net

TCP client/server sockets and a small HTTP server (libc via ffi).

```
import net
```

net - TCP sockets and a small HTTP server on top of libc (via ffi).

  import net
  # client
  let c = net.connect("example.com", 80, 5)          # host, port, timeout seconds
  c.send("GET / HTTP/1.0\r\nHost: example.com\r\n\r\n")
  println(c.recv(4096))
  c.close()

  # server (blocking, one connection at a time)
  let s = net.listen("127.0.0.1", 8080)
  let client = s.accept()
  client.send("hello\n")
  client.close()
  s.close()

  # HTTP server: handler(request) -> String, or {"status": 200, "headers": {...}, "body": "..."}
  # (use a named sig: a lambda body starting with { is parsed as a block)
  sig handle(req) { return {"status": 200, "body": "hi " + req["path"]} }
  net.http_serve("127.0.0.1", 8080, handle)

Sockets keep no mutable Vyron state, so they work with `let` or `var`.
Failures throw RuntimeException("net: ..."). IPv4 only. Linux / Android.

## Public API

- `public class Socket`
- `public class Server`
- `public sig connect(host: String, port: Int, timeout: Int = 0) -> Socket`
- `public sig listen(host: String, port: Int, backlog: Int = 16) -> Server`
- `public sig read_request(client: Socket)`
- `public sig write_response(client: Socket, response)`
- `public sig http_serve(host: String, port: Int, handler, max_requests: Int = 0, on_ready = null) -> Int`
