# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package net

# net - TCP sockets and a small HTTP server on top of libc (via ffi).
#
#   import net
#   # client
#   let c = net.connect("example.com", 80, 5)          # host, port, timeout seconds
#   c.send("GET / HTTP/1.0\r\nHost: example.com\r\n\r\n")
#   println(c.recv(4096))
#   c.close()
#
#   # server (blocking, one connection at a time)
#   let s = net.listen("127.0.0.1", 8080)
#   let client = s.accept()
#   client.send("hello\n")
#   client.close()
#   s.close()
#
#   # HTTP server: handler(request) -> String, or {"status": 200, "headers": {...}, "body": "..."}
#   # (use a named sig: a lambda body starting with { is parsed as a block)
#   sig handle(req) { return {"status": 200, "body": "hi " + req["path"]} }
#   net.http_serve("127.0.0.1", 8080, handle)
#
# Sockets keep no mutable Vyron state, so they work with `let` or `var`.
# Failures throw RuntimeException("net: ..."). IPv4 only. Linux / Android / macOS.

import ffi
import os

const AF_INET: Int = 2
const SOCK_STREAM: Int = 1
# Socket constants differ between Linux/Android and macOS (BSD).
sig is_macos() -> Bool { return os.platform() == "macos" }
sig sol_socket() -> Int { if is_macos() { return 65535 } return 1 }
sig so_reuseaddr() -> Int { if is_macos() { return 4 } return 2 }
sig so_rcvtimeo() -> Int { if is_macos() { return 4102 } return 20 }
sig so_sndtimeo() -> Int { if is_macos() { return 4101 } return 21 }
sig so_nosigpipe() -> Int { return 4130 }
# macOS has no MSG_NOSIGNAL; SO_NOSIGPIPE is set on each socket instead.
sig msg_nosignal() -> Int { if is_macos() { return 0 } return 16384 }

class NetApi {
  public var lib: ffi.Library
  public var socket_fn: ffi.Func
  public var connect_fn: ffi.Func
  public var bind_fn: ffi.Func
  public var listen_fn: ffi.Func
  public var accept_fn: ffi.Func
  public var send_fn: ffi.Func
  public var recv_fn: ffi.Func
  public var close_fn: ffi.Func
  public var setsockopt_fn: ffi.Func
  public var getsockname_fn: ffi.Func
  public var gai: ffi.Func
  public var freegai: ffi.Func
  public var strerror_fn: ffi.Func
  public var errno_fn: ffi.Func

  init() {
    this.lib = ffi.find(["libc.so.6", "libc.so", "libSystem.B.dylib"])
    this.socket_fn = this.lib.bind("socket", "i32(i32,i32,i32)")
    this.connect_fn = this.lib.bind("connect", "i32(i32,ptr,u32)")
    this.bind_fn = this.lib.bind("bind", "i32(i32,ptr,u32)")
    this.listen_fn = this.lib.bind("listen", "i32(i32,i32)")
    this.accept_fn = this.lib.bind("accept", "i32(i32,ptr,ptr)")
    this.send_fn = this.lib.bind("send", "i64(i32,ptr,u64,i32)")
    this.recv_fn = this.lib.bind("recv", "i64(i32,ptr,u64,i32)")
    this.close_fn = this.lib.bind("close", "i32(i32)")
    this.setsockopt_fn = this.lib.bind("setsockopt", "i32(i32,i32,i32,ptr,u32)")
    this.getsockname_fn = this.lib.bind("getsockname", "i32(i32,ptr,ptr)")
    this.gai = this.lib.bind("getaddrinfo", "i32(cstr,ptr,ptr,ptr)")
    this.freegai = this.lib.bind("freeaddrinfo", "void(ptr)")
    this.strerror_fn = this.lib.bind("strerror", "cstr(i32)")
    if this.lib.has("__errno_location") {
      this.errno_fn = this.lib.bind("__errno_location", "ptr()")
    } else if this.lib.has("__error") {
      this.errno_fn = this.lib.bind("__error", "ptr()")
    } else {
      this.errno_fn = this.lib.bind("__errno", "ptr()")
    }
  }

  public sig last_error() -> String {
    let p = this.errno_fn.call([])
    let code = ffi.peek_u32(p, 0)
    return this.strerror_fn.call([code])
  }
}

# Resolve a host name or dotted IPv4 to the 4 address bytes (network order).
# Dotted IPv4 literal -> its 4 bytes, or null when `host` is not one (no resolver needed).
sig parse_ipv4(host: String) {
  let parts = host.split(".")
  if len(parts) != 4 { return null }
  var out: Int[] = []
  for part in parts {
    if len(part) == 0 || len(part) > 3 { return null }
    for ch in part {
      if !"0123456789".contains(str(ch)) { return null }
    }
    let n = int(part)
    if n > 255 { return null }
    out.add(n)
  }
  return out
}

sig resolve(api: NetApi, host: String) -> Int[] {
  let literal = parse_ipv4(host)
  if literal != null { return literal }
  let hints = new ffi.Buffer(48)
  hints.set_u32(4, AF_INET)
  hints.set_u32(8, SOCK_STREAM)
  let result = new ffi.Buffer(8)
  let rc = api.gai.call([host, 0, hints.address, result.address])
  if rc != 0 {
    hints.free()
    result.free()
    ffi.fail("net: cannot resolve '" + host + "'")
  }
  let info = result.get_ptr(0)
  # struct addrinfo differs by libc: glibc/musl keep ai_addr at offset 24, bionic (Android) and
  # macOS put ai_canonname there and ai_addr at 32. Take the first non-null AF_INET sockaddr.
  var sockaddr = 0
  for off in [24, 32] {
    if sockaddr == 0 {
      let candidate = ffi.peek_ptr(info, off)
      if candidate != 0 && (ffi.peek_u8(candidate, 0) == AF_INET || ffi.peek_u8(candidate, 1) == AF_INET) {
        sockaddr = candidate
      }
    }
  }
  if sockaddr == 0 {
    api.freegai.call([info])
    hints.free()
    result.free()
    ffi.fail("net: no IPv4 address for '" + host + "'")
  }
  var bytes: Int[] = []
  var i = 0
  while i < 4 {
    bytes.add(ffi.peek_u8(sockaddr, 4 + i))
    i = i + 1
  }
  api.freegai.call([info])
  hints.free()
  result.free()
  return bytes
}

# sockaddr_in: Linux keeps family u16 @0 (little-endian); macOS has sin_len u8 @0
# and sin_family u8 @1. Port (big-endian) @2, address @4.
sig make_addr(ip: Int[], port: Int) -> ffi.Buffer {
  let a = new ffi.Buffer(16)
  if is_macos() {
    a.set(0, 16)
    a.set(1, AF_INET)
  } else {
    a.set(0, AF_INET)
    a.set(1, 0)
  }
  a.set(2, (port >> 8) & 255)
  a.set(3, port & 255)
  a.set(4, ip[0])
  a.set(5, ip[1])
  a.set(6, ip[2])
  a.set(7, ip[3])
  return a
}

# Suppress SIGPIPE on macOS sockets (no MSG_NOSIGNAL there).
sig mark_nosigpipe(api: NetApi, fd: Int) {
  if !is_macos() { return null }
  let one = new ffi.Buffer(8)
  one.set_u32(0, 1)
  api.setsockopt_fn.call([fd, sol_socket(), so_nosigpipe(), one.address, 4])
  one.free()
}

sig set_timeout(api: NetApi, fd: Int, seconds: Int) {
  if seconds <= 0 { return null }
  let tv = new ffi.Buffer(16)
  tv.set_u64(0, seconds)
  api.setsockopt_fn.call([fd, sol_socket(), so_rcvtimeo(), tv.address, 16])
  api.setsockopt_fn.call([fd, sol_socket(), so_sndtimeo(), tv.address, 16])
  tv.free()
}

public class Socket {
  public var fd: Int = -1
  public var peer: String = ""
  private var api: NetApi
  # Read-ahead lives in native memory (rb = data, st = [pos u32, len u32]) so a
  # Socket holds no mutable Vyron state and works through `let` or `var`.
  private var rb: ffi.Buffer
  private var st: ffi.Buffer

  init(fd: Int, peer: String) {
    this.fd = fd
    this.peer = peer
    this.api = new NetApi()
    this.rb = new ffi.Buffer(16384)
    this.st = new ffi.Buffer(8)
  }

  # Refill the read buffer (one recv of up to 16 KiB). False at end of stream.
  private sig fill() -> Bool {
    let n = this.api.recv_fn.call([this.fd, this.rb.address, 16384, 0])
    if n < 0 { ffi.fail("net: recv failed: " + this.api.last_error()) }
    this.st.set_u32(0, 0)
    this.st.set_u32(4, n)
    return n > 0
  }

  # Apply a send/receive timeout (seconds, 0 = none) to this connection.
  public sig set_timeout(seconds: Int) {
    set_timeout(this.api, this.fd, seconds)
  }

  # Send text; returns bytes sent. Sends everything or throws.
  public sig send(text: String) -> Int {
    return this.send_bytes(ffi.to_bytes(text))
  }

  public sig send_bytes(data: Int[]) -> Int {
    let buffer = ffi.buffer_of(data)
    var sent = 0
    let total = len(data)
    while sent < total {
      let n = this.api.send_fn.call([this.fd, buffer.raw + sent, total - sent, msg_nosignal()])
      if n <= 0 {
        buffer.free()
        ffi.fail("net: send failed: " + this.api.last_error())
      }
      sent = sent + n
    }
    buffer.free()
    return total
  }

  # Up to `max` bytes as text; "" means the peer closed the connection.
  public sig recv(max: Int = 4096) -> String {
    let buffer = new ffi.Buffer(max + 1)
    let n = this.api.recv_fn.call([this.fd, buffer.address, max, 0])
    if n < 0 {
      buffer.free()
      ffi.fail("net: recv failed: " + this.api.last_error())
    }
    buffer.set(n, 0)
    let text = buffer.text()
    buffer.free()
    return text
  }

  public sig recv_bytes(max: Int = 4096) -> Int[] {
    let buffer = new ffi.Buffer(max + 1)
    let n = this.api.recv_fn.call([this.fd, buffer.address, max, 0])
    if n < 0 {
      buffer.free()
      ffi.fail("net: recv failed: " + this.api.last_error())
    }
    var out = buffer.bytes(n)
    buffer.free()
    return out
  }

  # One line without the trailing \r\n; "" at end of stream. Lines longer than
  # `limit` bytes throw (protects servers from unbounded headers).
  public sig read_line(limit: Int = 65536) -> String {
    var acc: Int[] = []
    while true {
      var pos = this.st.get_u32(0)
      var have = this.st.get_u32(4)
      if pos >= have {
        if !this.fill() { return ffi.from_bytes(acc) }
        pos = 0
        have = this.st.get_u32(4)
      }
      let chunk = this.rb.bytes(have - pos, pos)
      var idx = -1
      var i = 0
      while i < len(chunk) {
        if chunk[i] == 10 {
          idx = i
          break
        }
        i = i + 1
      }
      if idx >= 0 {
        if len(acc) + idx > limit { ffi.fail("net: line longer than " + str(limit) + " bytes") }
        acc.extend(chunk.slice(0, idx))
        this.st.set_u32(0, pos + idx + 1)
        let n = len(acc)
        if n > 0 && acc[n - 1] == 13 { acc = acc.slice(0, n - 1) }
        return ffi.from_bytes(acc)
      }
      acc.extend(chunk)
      this.st.set_u32(0, have)
      if len(acc) > limit { ffi.fail("net: line longer than " + str(limit) + " bytes") }
    }
    return ""
  }

  # Exactly `count` bytes (fewer only if the peer closes early). Binary safe.
  public sig read_exact_bytes(count: Int) -> Int[] {
    var out: Int[] = []
    while len(out) < count {
      var pos = this.st.get_u32(0)
      var have = this.st.get_u32(4)
      if pos >= have {
        if !this.fill() { break }
        pos = 0
        have = this.st.get_u32(4)
      }
      var take = count - len(out)
      if take > have - pos { take = have - pos }
      out.extend(this.rb.bytes(take, pos))
      this.st.set_u32(0, pos + take)
    }
    return out
  }

  # Exactly `count` bytes as text (fewer only if the peer closes early).
  public sig read_exact(count: Int) -> String {
    return ffi.from_bytes(this.read_exact_bytes(count))
  }

  public sig close() -> Bool {
    this.rb.free()
    this.st.free()
    return this.api.close_fn.call([this.fd]) == 0
  }
}

public class Server {
  public var fd: Int = -1
  public var port: Int = 0
  private var api: NetApi

  init(fd: Int, port: Int) {
    this.fd = fd
    this.port = port
    this.api = new NetApi()
  }

  public sig accept(timeout: Int = 0) -> Socket {
    set_timeout(this.api, this.fd, timeout)
    let peer = new ffi.Buffer(16)
    let size = new ffi.Buffer(8)
    size.set_u32(0, 16)
    let client = this.api.accept_fn.call([this.fd, peer.address, size.address])
    if client < 0 {
      peer.free()
      size.free()
      ffi.fail("net: accept failed: " + this.api.last_error())
    }
    let who = str(peer.get(4)) + "." + str(peer.get(5)) + "." + str(peer.get(6)) + "." + str(peer.get(7)) + ":" + str(peer.get(2) * 256 + peer.get(3))
    peer.free()
    size.free()
    return new Socket(client, who)
  }

  public sig close() -> Bool {
    return this.api.close_fn.call([this.fd]) == 0
  }
}

# Connect to host:port. timeout (seconds, 0 = none) applies to send/recv.
private native sig __cap_require(kind: String, target: String) -> Bool = "__vyron_builtin_cap_require"

public sig connect(host: String, port: Int, timeout: Int = 0) -> Socket {
  __cap_require("net", host + ":" + str(port))
  let api = new NetApi()
  let ip = resolve(api, host)
  let fd = api.socket_fn.call([AF_INET, SOCK_STREAM, 0])
  if fd < 0 { ffi.fail("net: socket failed: " + api.last_error()) }
  mark_nosigpipe(api, fd)
  set_timeout(api, fd, timeout)
  let addr = make_addr(ip, port)
  let rc = api.connect_fn.call([fd, addr.address, 16])
  addr.free()
  if rc != 0 {
    let why = api.last_error()
    api.close_fn.call([fd])
    ffi.fail("net: cannot connect to " + host + ":" + str(port) + ": " + why)
  }
  return new Socket(fd, host + ":" + str(port))
}

# Listen on host:port (port 0 = pick a free port; read it from `server.port`).
public sig listen(host: String, port: Int, backlog: Int = 16) -> Server {
  __cap_require("net", host + ":" + str(port))
  let api = new NetApi()
  let ip = resolve(api, host)
  let fd = api.socket_fn.call([AF_INET, SOCK_STREAM, 0])
  if fd < 0 { ffi.fail("net: socket failed: " + api.last_error()) }
  mark_nosigpipe(api, fd)
  let one = new ffi.Buffer(8)
  one.set_u32(0, 1)
  api.setsockopt_fn.call([fd, sol_socket(), so_reuseaddr(), one.address, 4])
  one.free()
  let addr = make_addr(ip, port)
  if api.bind_fn.call([fd, addr.address, 16]) != 0 {
    let why = api.last_error()
    addr.free()
    api.close_fn.call([fd])
    ffi.fail("net: cannot bind " + host + ":" + str(port) + ": " + why)
  }
  var actual = port
  if port == 0 {
    let size = new ffi.Buffer(8)
    size.set_u32(0, 16)
    api.getsockname_fn.call([fd, addr.address, size.address])
    actual = addr.get(2) * 256 + addr.get(3)
    size.free()
  }
  addr.free()
  if api.listen_fn.call([fd, backlog]) != 0 {
    let why = api.last_error()
    api.close_fn.call([fd])
    ffi.fail("net: listen failed: " + why)
  }
  return new Server(fd, actual)
}

# --- HTTP ---------------------------------------------------------------------
public sig reason(status: Int) -> String {
  if status == 100 { return "Continue" }
  if status == 101 { return "Switching Protocols" }
  if status == 200 { return "OK" }
  if status == 201 { return "Created" }
  if status == 202 { return "Accepted" }
  if status == 204 { return "No Content" }
  if status == 206 { return "Partial Content" }
  if status == 301 { return "Moved Permanently" }
  if status == 302 { return "Found" }
  if status == 303 { return "See Other" }
  if status == 304 { return "Not Modified" }
  if status == 307 { return "Temporary Redirect" }
  if status == 308 { return "Permanent Redirect" }
  if status == 400 { return "Bad Request" }
  if status == 401 { return "Unauthorized" }
  if status == 403 { return "Forbidden" }
  if status == 404 { return "Not Found" }
  if status == 405 { return "Method Not Allowed" }
  if status == 406 { return "Not Acceptable" }
  if status == 408 { return "Request Timeout" }
  if status == 409 { return "Conflict" }
  if status == 410 { return "Gone" }
  if status == 411 { return "Length Required" }
  if status == 413 { return "Payload Too Large" }
  if status == 414 { return "URI Too Long" }
  if status == 415 { return "Unsupported Media Type" }
  if status == 422 { return "Unprocessable Entity" }
  if status == 429 { return "Too Many Requests" }
  if status == 431 { return "Request Header Fields Too Large" }
  if status == 500 { return "Internal Server Error" }
  if status == 501 { return "Not Implemented" }
  if status == 502 { return "Bad Gateway" }
  if status == 503 { return "Service Unavailable" }
  if status == 504 { return "Gateway Timeout" }
  return "Status"
}

sig parse_hex(text: String) -> Int {
  let t = text.trim().lower()
  var n = 0
  var i = 0
  while i < len(t) {
    let code = int(t[i])
    if code >= 48 && code <= 57 {
      n = n * 16 + code - 48
    } else if code >= 97 && code <= 102 {
      n = n * 16 + code - 87
    } else {
      break
    }
    i = i + 1
  }
  return n
}

# Read one HTTP/1.x request:
#   {method, path, query_string, version, headers (lower-case keys), body (text),
#    body_bytes (Int[]), ip}
# Bodies may use Content-Length or chunked transfer encoding. `max_body` (bytes)
# bounds memory; larger requests throw "net: request body too large".
# Returns null when the peer closes before sending anything.
public sig read_request(client: Socket, max_body: Int = 16777216) {
  let first = client.read_line(8192)
  if first == "" { return null }
  let parts = first.split(" ")
  if len(parts) < 3 { ffi.fail("net: malformed request line '" + first + "'") }
  var headers = {}
  var line = client.read_line(8192)
  var count = 0
  while line != "" {
    count = count + 1
    if count > 200 { ffi.fail("net: too many request headers") }
    let colon = line.find(":")
    if colon > 0 {
      let name = line.slice(0, colon).lower()
      let value = line.slice(colon + 1, len(line)).trim()
      if headers.has(name) { headers[name] = str(headers[name]) + ", " + value } else { headers[name] = value }
    }
    line = client.read_line(8192)
  }
  var body_bytes: Int[] = []
  let encoding = str(headers.get("transfer-encoding", "")).lower()
  if encoding.contains("chunked") {
    var size = parse_hex(client.read_line())
    while size > 0 {
      if len(body_bytes) + size > max_body { ffi.fail("net: request body too large") }
      body_bytes.extend(client.read_exact_bytes(size))
      client.read_line()
      size = parse_hex(client.read_line())
    }
    var trailer = client.read_line()
    while trailer != "" { trailer = client.read_line() }
  } else {
    let length = int(headers.get("content-length", "0"))
    if length > max_body { ffi.fail("net: request body too large") }
    if length > 0 { body_bytes = client.read_exact_bytes(length) }
  }
  var path = parts[1]
  var query = ""
  let q = path.find("?")
  if q >= 0 {
    query = path.slice(q + 1, len(path))
    path = path.slice(0, q)
  }
  var body = ""
  if len(body_bytes) > 0 { body = ffi.from_bytes(body_bytes) }
  return {"method": parts[0].upper(), "path": path, "query_string": query, "version": parts[2], "headers": headers, "body": body, "body_bytes": body_bytes, "ip": client.peer}
}

# Write a response. `response` is a String or a Dict:
#   status (Int), headers (Dict), body (String) or body_bytes (Int[]),
#   cookies (String[] of full Set-Cookie values, each sent as its own header).
# Content-Length is always exact; HEAD requests keep headers but drop the body
# when `head_only` is true.
public sig write_response(client: Socket, response, head_only: Bool = false) {
  var status = 200
  var payload: Int[] = []
  var headers = {}
  var cookies = []
  if is_string(response) {
    payload = ffi.to_bytes(response)
  } else {
    status = response.get("status", 200)
    headers = response.get("headers", {})
    cookies = response.get("cookies", [])
    let raw = response.get("body_bytes", null)
    if raw != null {
      payload = raw
    } else {
      payload = ffi.to_bytes(str(response.get("body", "")))
    }
  }
  var out = "HTTP/1.1 " + str(status) + " " + reason(status) + "\r\n"
  var has_type = false
  for key in headers.keys() {
    let lower = str(key).lower()
    if lower == "content-length" || lower == "connection" { continue }
    out = out + str(key) + ": " + str(headers[key]) + "\r\n"
    if lower == "content-type" { has_type = true }
  }
  for cookie in cookies { out = out + "Set-Cookie: " + str(cookie) + "\r\n" }
  if !has_type && status != 204 && status != 304 { out = out + "Content-Type: text/plain; charset=utf-8\r\n" }
  out = out + "Content-Length: " + str(len(payload)) + "\r\nConnection: close\r\n\r\n"
  var wire = ffi.to_bytes(out)
  if !head_only && status != 204 && status != 304 { wire.extend(payload) }
  client.send_bytes(wire)
}

# Serve HTTP on host:port. `handler(request)` returns a String body or a Dict
# {status, headers, body | body_bytes, cookies}. Handler exceptions become HTTP
# 500; malformed or oversized requests are answered 400 / 413 and the server
# keeps running. Stops after `max_requests` (0 = run forever). Returns the number
# of requests served.
# options: {"timeout": seconds per connection (default 15), "max_body": bytes (default 16 MiB)}
public sig http_serve(host: String, port: Int, handler, max_requests: Int = 0, on_ready = null, options = {}) -> Int {
  let server = listen(host, port)
  if on_ready != null { on_ready(server.port) }
  let timeout = options.get("timeout", 15)
  let max_body = options.get("max_body", 16777216)
  var served = 0
  while max_requests == 0 || served < max_requests {
    # accept() wakes up every second: the VM only notices Ctrl+C between instructions, and a blocking
    # accept() never returns to it. A timeout (or an interrupted call) just means "check again".
    var client = null
    try {
      client = server.accept(1)
    } catch e {
      let why = e.message
      # EAGAIN/EINTR wording differs by libc: glibc "Resource temporarily unavailable", bionic "Try again"
      if why.contains("temporarily unavailable") || why.contains("Try again") || why.contains("would block") || why.contains("Interrupted") { continue }
      throw e
    }
    client.set_timeout(timeout)
    try {
      var request = null
      try {
        request = read_request(client, max_body)
      } catch e {
        var code = 400
        if e.message.contains("too large") { code = 413 }
        if e.message.contains("recv failed") { code = 408 }
        if e.message.contains("longer than") || e.message.contains("too many request headers") { code = 431 }
        try { write_response(client, {"status": code, "body": e.message}) } catch _ {
        }
      }
      if request != null {
        var response = null
        try {
          response = handler(request)
        } catch e {
          var text = "internal error"
          if type_name(e) != "string" { text = e.message }
          response = {"status": 500, "body": text}
        }
        write_response(client, response, request["method"] == "HEAD")
      }
    } catch _ {
    }
    client.close()
    served = served + 1
  }
  server.close()
  return served
}
