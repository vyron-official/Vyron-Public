# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package web

# web - a production-minded web framework on top of `net`.
#
#   import web
#   var app = web.app()                                    # use var: routes are added to it
#
#   sig hello(req) { return web.text("hello " + req["params"]["name"]) }
#   sig user(req) { return web.json({"id": req["params"]["id"]}) }     # :id<int> -> Int
#   sig add(req) { return web.json({"sum": req["json"]["a"] + req["json"]["b"]}, 201) }
#   app.use(web.logger())                                  # middleware: (req, next) -> response
#   app.use(web.security_headers())
#   app.on_get("/hello/:name", hello)
#   app.on_get("/users/:id<int>", user)
#   app.on_post("/add", add)
#   app.serve_dir("/assets", "./public", {"max_age": 3600})   # ETag, 304, Range, safe paths
#   app.serve("127.0.0.1", 8080)                           # app.serve(h, p, 5) stops after 5 requests
#
# Features
#   routing      :name, :name<int>, *rest, groups (app.group("/api")), any(), HEAD/OPTIONS/405+Allow
#   request      method path query_string query params headers cookies form files json body
#                body_bytes ip  (json/form/multipart parsed from Content-Type; bad JSON -> 400)
#   responses    text html json bytes file download redirect status no_content, set_cookie,
#                with_header; a handler may also return a String, a {status, headers, body |
#                body_bytes, cookies} Dict, or null (204)
#   middleware   app.use(fn) with fn(req, next); built in: logger, cors, gzip, basic_auth,
#                security_headers, rate_limit
#   errors       abort(status, message) from anywhere; app.on_error(fn(req, message)),
#                app.on_not_found(fn(req)); uncaught exceptions -> 500
#   sessions     signed cookies: sign/unsign, load_session/save_session (HMAC-SHA256)
#   templates    render("Hi {{ name }} {{#each xs}}{{this}}{{/each}}", ctx) with HTML escaping
#   testing      app.request("GET", "/x") runs the whole stack in-process, no sockets
#
# Immutability: the App must be held by `var` (routes are added); request dicts are
# plain data and may be modified by handlers.

import net
import json
import url
import exception
import ffi
import zlib
import openssl
import base64
import time
import regex

# ---------------------------------------------------------------- errors
public sig abort(status: Int, message: String = "") {
  var text = message
  if text == "" { text = net.reason(status) }
  throw new exception.RuntimeException("web.abort:" + str(status) + ":" + text)
}

# ---------------------------------------------------------------- responses
public sig text(body: String, status: Int = 200) {
  return {"status": status, "headers": {"Content-Type": "text/plain; charset=utf-8"}, "body": body}
}

public sig html(body: String, status: Int = 200) {
  return {"status": status, "headers": {"Content-Type": "text/html; charset=utf-8"}, "body": body}
}

public sig json_response(value, status: Int = 200) {
  return {"status": status, "headers": {"Content-Type": "application/json"}, "body": json.stringify(value)}
}

# Short alias: web.json(value, status)
public sig json(value, status: Int = 200) {
  return json_response(value, status)
}

public sig redirect(location: String, status: Int = 302) {
  return {"status": status, "headers": {"Location": location}, "body": ""}
}

public sig status(code: Int, body: String = "") {
  return {"status": code, "headers": {"Content-Type": "text/plain; charset=utf-8"}, "body": body}
}

public sig no_content() {
  return {"status": 204, "headers": {}, "body": ""}
}

# Binary response.
public sig bytes(data: Int[], content_type: String = "application/octet-stream", status: Int = 200) {
  return {"status": status, "headers": {"Content-Type": content_type}, "body_bytes": data}
}

# Copy of `response` with one header added or replaced.
public sig with_header(response, name: String, value: String) {
  var out = {}
  for key in response.keys() { out[key] = response[key] }
  var headers = {}
  for key in response.get("headers", {}).keys() { headers[key] = response["headers"][key] }
  headers[name] = value
  out["headers"] = headers
  return out
}

# Copy of `response` with a Set-Cookie. options: max_age, path ("/"), domain, secure,
# http_only (true), same_site ("Lax").
public sig set_cookie(response, name: String, value: String, options = {}) {
  var out = {}
  for key in response.keys() { out[key] = response[key] }
  var cookies = []
  for c in response.get("cookies", []) { cookies.add(c) }
  var line = name + "=" + url.encode(value) + "; Path=" + str(options.get("path", "/"))
  if options.has("max_age") { line = line + "; Max-Age=" + str(options["max_age"]) }
  if options.has("domain") { line = line + "; Domain=" + str(options["domain"]) }
  if options.get("secure", false) { line = line + "; Secure" }
  if options.get("http_only", true) { line = line + "; HttpOnly" }
  line = line + "; SameSite=" + str(options.get("same_site", "Lax"))
  cookies.add(line)
  out["cookies"] = cookies
  return out
}

public sig delete_cookie(response, name: String, path: String = "/") {
  return set_cookie(response, name, "", {"max_age": 0, "path": path})
}

# ---------------------------------------------------------------- validation
# abort with a JSON body, e.g. web.abort_json(422, {"errors": {...}})
public sig abort_json(status: Int, value) {
  throw new exception.RuntimeException("web.abort:" + str(status) + ":" + json.stringify(value))
}

sig type_ok(value, kind: String) -> Bool {
  let t = type_name(value)
  if kind == "string" { return t == "string" }
  if kind == "int" { return t == "int" }
  if kind == "float" { return t == "float" || t == "int" }
  if kind == "bool" { return t == "bool" }
  if kind == "list" { return t != "string" && t != "int" && t != "float" && t != "bool" && t != "map" && t != "dict" && value != null }
  if kind == "dict" { return t == "map" || t == "dict" }
  return true
}

sig coerce(value, kind: String) {
  # form/query values arrive as text; convert when the schema asks for a number/bool
  if !is_string(value) { return value }
  if kind == "int" {
    if is_int_text(value) { return int(value) }
  } else if kind == "float" {
    if is_int_text(value) { return float(value) }
    if value.contains(".") && is_int_text(value.replace(".", "")) { return float(value) }
  } else if kind == "bool" {
    let v = value.lower()
    if v == "true" || v == "1" || v == "on" || v == "yes" { return true }
    if v == "false" || v == "0" || v == "off" || v == "no" { return false }
  }
  return value
}

# Validate `data` (a Dict) against `schema`:
#   {"name": {"type": "string", "required": true, "min": 1, "max": 50, "pattern": "^[a-z]+$",
#             "choices": ["a", "b"], "default": "x"}, "age": {"type": "int", "min": 0, "max": 150}}
# type: string int float bool list dict any. min/max bound the value (numbers) or the
# length (strings/lists). Text values are coerced for int/float/bool (forms and queries).
# Returns {"ok": Bool, "errors": {field: message}, "value": cleaned Dict (known fields only)}.
public sig validate(data, schema) {
  var errors = {}
  var clean = {}
  let source = data
  for field in schema.keys() {
    let rule = schema[field]
    let kind = str(rule.get("type", "any"))
    var present = source != null && source.has(field) && source[field] != null
    if present && is_string(source[field]) && kind != "string" && kind != "any" && source[field] == "" { present = false }
    if !present {
      if rule.has("default") {
        clean[field] = rule["default"]
      } else if rule.get("required", false) {
        errors[field] = field + " is required"
      }
      continue
    }
    let v = coerce(source[field], kind)
    if !type_ok(v, kind) {
      errors[field] = field + " must be " + (kind == "int" ? "an integer" : "a " + kind)
      continue
    }
    var size = v
    if is_string(v) || kind == "list" { size = len(v) }
    if rule.has("min") && (kind == "int" || kind == "float" || is_string(v) || kind == "list") && size < rule["min"] {
      errors[field] = field + (is_string(v) || kind == "list" ? " must have at least " + str(rule["min"]) + (is_string(v) ? " characters" : " items") : " must be at least " + str(rule["min"]))
      continue
    }
    if rule.has("max") && (kind == "int" || kind == "float" || is_string(v) || kind == "list") && size > rule["max"] {
      errors[field] = field + (is_string(v) || kind == "list" ? " must have at most " + str(rule["max"]) + (is_string(v) ? " characters" : " items") : " must be at most " + str(rule["max"]))
      continue
    }
    if rule.has("choices") && !rule["choices"].contains(v) {
      var names = []
      for c in rule["choices"] { names.add(str(c)) }
      errors[field] = field + " must be one of " + ", ".join(names)
      continue
    }
    if rule.has("pattern") && is_string(v) && !regex.compile(str(rule["pattern"])).test(v) {
      errors[field] = field + " has an invalid format"
      continue
    }
    clean[field] = v
  }
  return {"ok": len(errors) == 0, "errors": errors, "value": clean}
}

# Validate and return the cleaned Dict, or abort 422 with {"error": "validation failed", "errors": {...}}.
public sig require(data, schema) {
  let r = validate(data, schema)
  if !r["ok"] { abort_json(422, {"error": "validation failed", "errors": r["errors"]}) }
  return r["value"]
}

# JSON body validated against `schema` (400 if the body is not a JSON object).
public sig body_json(req, schema) {
  let b = req["json"]
  if b == null || !type_ok(b, "dict") { abort_json(400, {"error": "expected a JSON object body"}) }
  return require(b, schema)
}

public sig form_data(req, schema) { return require(req["form"], schema) }
public sig query_data(req, schema) { return require(req["query"], schema) }

# CSRF protection tied to the signed session: put csrf_token() in forms, call check_csrf() in POST handlers.
public sig csrf_token(req, secret: String) -> String {
  var sess = load_session(req, secret)
  if sess.has("csrf") { return sess["csrf"] }
  if !req.has("_csrf") { req["_csrf"] = openssl.random_hex(16) }
  return req["_csrf"]
}

# Response helper: attach the session (with CSRF token) to a response.
public sig with_csrf(response, req, secret: String) {
  var sess = load_session(req, secret)
  if !sess.has("csrf") { sess["csrf"] = csrf_token(req, secret) }
  return save_session(response, sess, secret)
}

public sig check_csrf(req, secret: String) {
  let sess = load_session(req, secret)
  let sent = str(req["form"].get("_csrf", req["headers"].get("x-csrf-token", "")))
  if !sess.has("csrf") || !openssl.constant_time_equal(str(sess["csrf"]), sent) { abort(403, "invalid CSRF token") }
}

# ---------------------------------------------------------------- MIME types
public sig mime_type(path: String) -> String {
  let dot = path.last_index_of(".")
  if dot < 0 { return "application/octet-stream" }
  let ext = path.slice(dot + 1, len(path)).lower()
  if ext == "html" || ext == "htm" { return "text/html; charset=utf-8" }
  if ext == "css" { return "text/css; charset=utf-8" }
  if ext == "js" || ext == "mjs" { return "text/javascript; charset=utf-8" }
  if ext == "json" { return "application/json" }
  if ext == "txt" || ext == "md" || ext == "vy" { return "text/plain; charset=utf-8" }
  if ext == "xml" { return "application/xml" }
  if ext == "csv" { return "text/csv; charset=utf-8" }
  if ext == "svg" { return "image/svg+xml" }
  if ext == "png" { return "image/png" }
  if ext == "jpg" || ext == "jpeg" { return "image/jpeg" }
  if ext == "gif" { return "image/gif" }
  if ext == "webp" { return "image/webp" }
  if ext == "ico" { return "image/x-icon" }
  if ext == "woff2" { return "font/woff2" }
  if ext == "woff" { return "font/woff" }
  if ext == "ttf" { return "font/ttf" }
  if ext == "pdf" { return "application/pdf" }
  if ext == "zip" { return "application/zip" }
  if ext == "gz" { return "application/gzip" }
  if ext == "wasm" { return "application/wasm" }
  if ext == "mp3" { return "audio/mpeg" }
  if ext == "mp4" { return "video/mp4" }
  if ext == "webm" { return "video/webm" }
  return "application/octet-stream"
}

sig etag_for(data: Int[]) -> String {
  return "\"" + str(len(data)) + "-" + str(zlib.crc32_bytes(data)) + "\""
}

# Respond with a file's bytes (404 when missing). Adds Content-Type, ETag and, when
# `req` is given, honours If-None-Match (304) and a single Range (206).
public sig file(path: String, req = null, max_age: Int = 0, content_type: String = "") {
  if !ffi.exists(path) { return status(404, "not found") }
  let data = ffi.read_file_bytes(path)
  var ctype = content_type
  if ctype == "" { ctype = mime_type(path) }
  let tag = etag_for(data)
  var headers = {"Content-Type": ctype, "ETag": tag, "Accept-Ranges": "bytes"}
  if max_age > 0 { headers["Cache-Control"] = "public, max-age=" + str(max_age) } else { headers["Cache-Control"] = "no-cache" }
  if req != null {
    let inm = req["headers"].get("if-none-match", "")
    if inm == tag { return {"status": 304, "headers": headers, "body": ""} }
    let range = req["headers"].get("range", "")
    if range.starts_with("bytes=") && !range.contains(",") {
      let spec = range.slice(6, len(range))
      let dash = spec.find("-")
      if dash >= 0 {
        let from_text = spec.slice(0, dash)
        let to_text = spec.slice(dash + 1, len(spec))
        var first = 0
        var last = len(data) - 1
        if from_text == "" {
          first = len(data) - int(to_text)
        } else {
          first = int(from_text)
          if to_text != "" { last = int(to_text) }
        }
        if first < 0 { first = 0 }
        if last >= len(data) { last = len(data) - 1 }
        if first > last || first >= len(data) {
          return {"status": 416, "headers": {"Content-Range": "bytes */" + str(len(data))}, "body": ""}
        }
        headers["Content-Range"] = "bytes " + str(first) + "-" + str(last) + "/" + str(len(data))
        return {"status": 206, "headers": headers, "body_bytes": data.slice(first, last + 1)}
      }
    }
  }
  return {"status": 200, "headers": headers, "body_bytes": data}
}

# Like file() but asks the browser to save it (optional download name).
public sig download(path: String, name: String = "") {
  var filename = name
  if filename == "" {
    let slash = path.last_index_of("/")
    filename = path.slice(slash + 1, len(path))
  }
  var r = file(path)
  if r["status"] == 200 { return with_header(r, "Content-Disposition", "attachment; filename=\"" + filename + "\"") }
  return r
}

# ---------------------------------------------------------------- signing & sessions
public sig sign(value: String, secret: String) -> String {
  return value + "." + openssl.hmac_hex("sha256", secret, value)
}

# Returns the original value, or null when the signature is wrong.
public sig unsign(signed: String, secret: String) {
  let dot = signed.last_index_of(".")
  if dot < 0 { return null }
  let value = signed.slice(0, dot)
  let want = openssl.hmac_hex("sha256", secret, value)
  if openssl.constant_time_equal(want, signed.slice(dot + 1, len(signed))) { return value }
  return null
}

# Session = JSON object stored client-side in a signed (tamper-proof, not secret) cookie.
public sig load_session(req, secret: String, cookie_name: String = "vy_session") {
  let raw = req["cookies"].get(cookie_name, "")
  if raw == "" { return {} }
  let value = unsign(raw, secret)
  if value == null { return {} }
  try {
    return json.parse(base64.decode_text(value))
  } catch e {
    return {}
  }
}

public sig save_session(response, data, secret: String, cookie_name: String = "vy_session", options = {}) {
  let payload = base64.encode_url(ffi.to_bytes(json.stringify(data)))
  return set_cookie(response, cookie_name, sign(payload, secret), options)
}

# ---------------------------------------------------------------- templates
sig html_escape(value: String) -> String {
  var out = ""
  var i = 0
  while i < len(value) {
    let c = value[i]
    if c == '&' {
      out = out + "&amp;"
    } else if c == '<' {
      out = out + "&lt;"
    } else if c == '>' {
      out = out + "&gt;"
    } else if c == '"' {
      out = out + "&quot;"
    } else if c == '\'' {
      out = out + "&#39;"
    } else {
      out = out + c
    }
    i = i + 1
  }
  return out
}

public sig escape(value) -> String {
  if value == null { return "" }
  return html_escape(str(value))
}

sig truthy(v) -> Bool {
  if v == null { return false }
  if is_string(v) { return v != "" }
  if type_name(v) == "bool" { return v }
  if type_name(v) == "int" { return v != 0 }
  if type_name(v) == "float" { return v != 0.0 }
  return len(v) > 0
}

sig lookup(ctx, path: String) {
  let name = path.trim()
  if name == "this" || name == "." { return ctx.get("this", null) }
  var cur = ctx
  for part in name.split(".") {
    if cur == null { return null }
    if type_name(cur) == "string" || type_name(cur) == "int" { return null }
    if cur.has(part) {
      cur = cur[part]
    } else if cur.has("this") && part == name {
      cur = cur["this"]
      if type_name(cur) != "string" && type_name(cur) != "int" && cur.has(part) { cur = cur[part] } else { return null }
    } else {
      return null
    }
  }
  return cur
}

sig apply_filter(value, filter: String) {
  let f = filter.trim()
  if f == "upper" { return str(value).upper() }
  if f == "lower" { return str(value).lower() }
  if f == "trim" { return str(value).trim() }
  if f == "json" { return json.stringify(value) }
  if f == "length" {
    if value == null { return 0 }
    return len(value)
  }
  if f == "url" { return url.encode(str(value)) }
  return value
}

sig eval_expr(ctx, expr: String) {
  let parts = expr.split("|")
  var value = lookup(ctx, parts[0])
  var i = 1
  while i < len(parts) {
    value = apply_filter(value, parts[i])
    i = i + 1
  }
  return value
}

# Split a template into tokens: text, {{ var }}, {{{ raw }}}, {{#if x}}, {{else}}, {{/if}}, ...
sig tokenize(source: String) {
  var tokens = []
  var pos = 0
  let n = len(source)
  while pos < n {
    let open = source.find("{{", pos)
    if open < 0 {
      tokens.add({"t": "text", "v": source.slice(pos, n)})
      break
    }
    if open > pos { tokens.add({"t": "text", "v": source.slice(pos, open)}) }
    var raw = false
    var close = -1
    var inner = ""
    if source.slice(open, open + 3) == "{{{" {
      close = source.find("}}}", open + 3)
      if close < 0 { ffi.fail("web: unclosed {{{ in template") }
      inner = source.slice(open + 3, close).trim()
      raw = true
      pos = close + 3
    } else {
      close = source.find("}}", open + 2)
      if close < 0 { ffi.fail("web: unclosed {{ in template") }
      inner = source.slice(open + 2, close).trim()
      pos = close + 2
    }
    if raw {
      tokens.add({"t": "raw", "v": inner})
    } else if inner.starts_with("#") {
      let sp = inner.find(" ")
      var kind = inner.slice(1, len(inner))
      var arg = ""
      if sp > 0 {
        kind = inner.slice(1, sp)
        arg = inner.slice(sp + 1, len(inner)).trim()
      }
      tokens.add({"t": "open", "k": kind, "v": arg})
    } else if inner.starts_with("/") {
      tokens.add({"t": "close", "k": inner.slice(1, len(inner))})
    } else if inner == "else" {
      tokens.add({"t": "else"})
    } else if inner.starts_with("!") {
      tokens.add({"t": "text", "v": ""})
    } else {
      tokens.add({"t": "var", "v": inner})
    }
  }
  return tokens
}

# Build a tree from tokens[start..]; returns {nodes, next}. Stops at {{/..}} or {{else}}.
sig build_tree(tokens, start: Int) {
  var nodes = []
  var i = start
  while i < len(tokens) {
    let tok = tokens[i]
    if tok["t"] == "close" || tok["t"] == "else" { return {"nodes": nodes, "next": i} }
    if tok["t"] == "open" {
      let body = build_tree(tokens, i + 1)
      var alt = []
      var j = body["next"]
      if j < len(tokens) && tokens[j]["t"] == "else" {
        let other = build_tree(tokens, j + 1)
        alt = other["nodes"]
        j = other["next"]
      }
      if j >= len(tokens) || tokens[j]["t"] != "close" { ffi.fail("web: missing {{/" + str(tok["k"]) + "}} in template") }
      nodes.add({"t": "block", "k": tok["k"], "v": tok["v"], "body": body["nodes"], "alt": alt})
      i = j + 1
    } else {
      nodes.add(tok)
      i = i + 1
    }
  }
  return {"nodes": nodes, "next": i}
}

sig render_nodes(nodes, ctx) -> String {
  var out = ""
  for node in nodes {
    let t = node["t"]
    if t == "text" {
      out = out + node["v"]
    } else if t == "var" {
      out = out + escape(eval_expr(ctx, node["v"]))
    } else if t == "raw" {
      let v = eval_expr(ctx, node["v"])
      if v != null { out = out + str(v) }
    } else if t == "block" {
      let kind = node["k"]
      let value = eval_expr(ctx, node["v"])
      if kind == "if" || kind == "unless" {
        var ok = truthy(value)
        if kind == "unless" { ok = !ok }
        if ok { out = out + render_nodes(node["body"], ctx) } else { out = out + render_nodes(node["alt"], ctx) }
      } else if kind == "each" {
        if value == null || len(value) == 0 {
          out = out + render_nodes(node["alt"], ctx)
        } else {
          var index = 0
          var items = value
          if type_name(value) == "map" || type_name(value) == "dict" { items = value.keys() }
          for item in items {
            var scope = {}
            for key in ctx.keys() { scope[key] = ctx[key] }
            scope["this"] = item
            scope["@index"] = index
            scope["@number"] = index + 1
            if type_name(item) != "string" && type_name(item) != "int" && type_name(item) != "float" && type_name(item) != "bool" && type_name(item) != "array[int]" {
              if type_name(item) == "map" || type_name(item) == "dict" {
                for key in item.keys() { scope[key] = item[key] }
              }
            }
            out = out + render_nodes(node["body"], scope)
            index = index + 1
          }
        }
      }
    }
  }
  return out
}

# Mustache-style templates. {{ x }} is HTML-escaped, {{{ x }}} is raw, {{ a.b | upper }}
# applies filters (upper lower trim json length url), {{#if x}}..{{else}}..{{/if}},
# {{#unless x}}, {{#each xs}}{{this}} {{@index}} {{name}}{{/each}}, {{! comment }}.
public sig render(template: String, context = {}) -> String {
  let tree = build_tree(tokenize(template), 0)
  if tree["next"] < len(tokenize(template)) { ffi.fail("web: unexpected {{/..}} or {{else}} in template") }
  return render_nodes(tree["nodes"], context)
}

# Render a template file and wrap it as an HTML response.
public sig render_file(path: String, context = {}, status_code: Int = 200) {
  if !ffi.exists(path) { ffi.fail("web: template '" + path + "' not found") }
  return html(render(ffi.from_bytes(ffi.read_file_bytes(path)), context), status_code)
}

# ---------------------------------------------------------------- request parsing
public sig parse_cookies(header: String) {
  var out = {}
  for part in header.split(";") {
    let p = part.trim()
    let eq = p.find("=")
    if eq > 0 { out[p.slice(0, eq)] = url.decode(p.slice(eq + 1, len(p))) }
  }
  return out
}

sig find_bytes(hay: Int[], needle: Int[], begin: Int) -> Int {
  let n = len(hay)
  let m = len(needle)
  var i = begin
  while i + m <= n {
    if hay[i] == needle[0] {
      var k = 1
      var ok = true
      while k < m {
        if hay[i + k] != needle[k] {
          ok = false
          break
        }
        k = k + 1
      }
      if ok { return i }
    }
    i = i + 1
  }
  return -1
}

sig header_param(header: String, key: String) -> String {
  # extract key="value" or key=value from a header such as Content-Disposition
  let marker = key + "="
  let at = header.find(marker)
  if at < 0 { return "" }
  var rest = header.slice(at + len(marker), len(header))
  if rest.starts_with("\"") {
    rest = rest.slice(1, len(rest))
    let end = rest.find("\"")
    if end < 0 { return rest }
    return rest.slice(0, end)
  }
  let semi = rest.find(";")
  if semi >= 0 { return rest.slice(0, semi).trim() }
  return rest.trim()
}

# multipart/form-data -> {"fields": {name: text}, "files": {name: {filename, content_type, data, size}}}
public sig parse_multipart(content_type: String, body: Int[]) {
  var fields = {}
  var files = {}
  let boundary = header_param(content_type, "boundary")
  if boundary == "" { return {"fields": fields, "files": files} }
  let delim = ffi.to_bytes("--" + boundary)
  let crlf2 = [13, 10, 13, 10]
  var pos = find_bytes(body, delim, 0)
  while pos >= 0 {
    let start = pos + len(delim)
    if start + 2 > len(body) { break }
    if body[start] == 45 && body[start + 1] == 45 { break }
    let next = find_bytes(body, delim, start)
    if next < 0 { break }
    # part = body[start+2 .. next-2]  (skip CRLF after boundary and CRLF before next)
    let part = body.slice(start + 2, next - 2)
    let split = find_bytes(part, crlf2, 0)
    if split >= 0 {
      let head = ffi.from_bytes(part.slice(0, split))
      let data = part.slice(split + 4, len(part))
      var disposition = ""
      var ptype = "text/plain"
      for line in head.split("\r\n") {
        let lower = line.lower()
        if lower.starts_with("content-disposition:") { disposition = line }
        if lower.starts_with("content-type:") { ptype = line.slice(13, len(line)).trim() }
      }
      let name = header_param(disposition, "name")
      if disposition.contains("filename=") {
        files[name] = {"filename": header_param(disposition, "filename"), "content_type": ptype, "data": data, "size": len(data)}
      } else if name != "" {
        fields[name] = ffi.from_bytes(data)
      }
    }
    pos = next
  }
  return {"fields": fields, "files": files}
}

# ---------------------------------------------------------------- routing
sig split_path(path: String) {
  var parts = []
  for p in path.split("/") {
    if p != "" { parts.add(p) }
  }
  return parts
}

sig is_int_text(s: String) -> Bool {
  if len(s) == 0 { return false }
  var i = 0
  if s[0] == '-' { i = 1 }
  if i >= len(s) { return false }
  while i < len(s) {
    let c = int(s[i])
    if c < 48 || c > 57 { return false }
    i = i + 1
  }
  return true
}

# Returns the params Dict when `pattern` matches `path`, else null.
# Pattern segments: literal, :name, :name<int>, *rest
sig match_route(pattern: String, path: String) {
  let want = split_path(pattern)
  let have = split_path(path)
  var params = {}
  var i = 0
  while i < len(want) {
    let w = want[i]
    if w.starts_with("*") {
      var rest = []
      var k = i
      while k < len(have) {
        rest.add(have[k])
        k = k + 1
      }
      params[w.slice(1, len(w))] = "/".join(rest)
      return params
    }
    if i >= len(have) { return null }
    if w.starts_with(":") {
      var name = w.slice(1, len(w))
      var kind = ""
      let lt = name.find("<")
      if lt > 0 && name.ends_with(">") {
        kind = name.slice(lt + 1, len(name) - 1)
        name = name.slice(0, lt)
      }
      let value = url.decode(have[i])
      if kind == "int" {
        if !is_int_text(value) { return null }
        params[name] = int(value)
      } else {
        params[name] = value
      }
    } else if w != have[i] {
      return null
    }
    i = i + 1
  }
  if len(have) != len(want) { return null }
  return params
}

# Default error body: JSON when the message is JSON or the client asked for JSON, else text.
sig error_response(request, code: Int, message: String) {
  var rid = ""
  if request != null && request.has("id") { rid = str(request["id"]) }
  var headers = {}
  if rid != "" { headers["X-Request-ID"] = rid }
  if message.starts_with("{") || message.starts_with("[") {
    headers["Content-Type"] = "application/json"
    return {"status": code, "headers": headers, "body": message}
  }
  let accept = request != null && request.has("headers") ? str(request["headers"].get("accept", "")) : ""
  if accept.contains("application/json") {
    headers["Content-Type"] = "application/json"
    var body = {"error": message, "status": code}
    if rid != "" { body["request_id"] = rid }
    return {"status": code, "headers": headers, "body": json.stringify(body)}
  }
  headers["Content-Type"] = "text/plain; charset=utf-8"
  return {"status": code, "headers": headers, "body": message}
}

sig normalize_response(response) {
  if response == null { return {"status": 204, "headers": {}, "body": ""} }
  if is_string(response) { return {"status": 200, "headers": {"Content-Type": "text/html; charset=utf-8"}, "body": response} }
  return response
}

sig lower_headers(headers) {
  var out = {}
  for key in headers.keys() { out[str(key).lower()] = str(headers[key]) }
  return out
}

public class Group {
  public var app: App
  public var prefix: String = ""

  init(app: App, prefix: String) {
    this.app = app
    this.prefix = prefix
  }

  public sig route(method: String, pattern: String, handler) { this.app.route(method, this.prefix + pattern, handler) }
  public sig on_get(pattern: String, handler) { this.route("GET", pattern, handler) }
  public sig on_post(pattern: String, handler) { this.route("POST", pattern, handler) }
  public sig on_put(pattern: String, handler) { this.route("PUT", pattern, handler) }
  public sig on_patch(pattern: String, handler) { this.route("PATCH", pattern, handler) }
  public sig on_delete(pattern: String, handler) { this.route("DELETE", pattern, handler) }
  public sig any(pattern: String, handler) { this.route("*", pattern, handler) }
  public sig group(prefix: String) -> Group { return new Group(this.app, this.prefix + prefix) }
}

public class App {
  public var methods = []
  public var patterns = []
  public var handlers = []
  public var middleware = []
  public var statics = []
  public var error_handler = null
  public var not_found_handler = null
  # Production behaviour: unexpected exceptions are logged on the server and the client only sees
  # "internal server error". Set debug = true (app.set_debug(true)) to expose the real message while developing.
  public var debug: Bool = false
  public var log_errors: Bool = true
  public var ready_check = null

  public sig set_debug(on: Bool = true) { this.debug = on }

  public sig route(method: String, pattern: String, handler) {
    this.methods.add(method.upper())
    this.patterns.add(pattern)
    this.handlers.add(handler)
  }

  public sig on_get(pattern: String, handler) { this.route("GET", pattern, handler) }
  public sig on_post(pattern: String, handler) { this.route("POST", pattern, handler) }
  public sig on_put(pattern: String, handler) { this.route("PUT", pattern, handler) }
  public sig on_patch(pattern: String, handler) { this.route("PATCH", pattern, handler) }
  public sig on_delete(pattern: String, handler) { this.route("DELETE", pattern, handler) }
  public sig on_head(pattern: String, handler) { this.route("HEAD", pattern, handler) }
  public sig on_options(pattern: String, handler) { this.route("OPTIONS", pattern, handler) }
  public sig any(pattern: String, handler) { this.route("*", pattern, handler) }

  public sig group(prefix: String) -> Group { return new Group(this, prefix) }

  # Middleware: fn(req, next) -> response, where next(req) runs the rest of the chain.
  public sig use(middleware_fn) { this.middleware.add(middleware_fn) }

  # Serve files under `directory` at URL `prefix`. options: max_age (seconds), index ("index.html").
  public sig serve_dir(prefix: String, directory: String, options = {}) {
    var p = prefix
    if p.ends_with("/") && len(p) > 1 { p = p.slice(0, len(p) - 1) }
    this.statics.add({"prefix": p, "dir": directory, "max_age": options.get("max_age", 0), "index": options.get("index", "index.html")})
  }

  # Serve a template file at `pattern`. `context` is a Dict or a function (req) -> Dict.
  public sig on_page(pattern: String, template_path: String, context = {}) {
    this.route("GET", pattern, (req) => {
      var ctx = context
      if type_name(context) != "dict" { ctx = context(req) }
      return render_file(template_path, ctx)
    })
  }

  public sig on_error(handler) { this.error_handler = handler }
  public sig on_not_found(handler) { this.not_found_handler = handler }

  sig serve_static(req) {
    if req["method"] != "GET" && req["method"] != "HEAD" { return null }
    for entry in this.statics {
      let prefix = entry["prefix"]
      let path = req["path"]
      var rel = ""
      if prefix == "/" || prefix == "" {
        rel = path
      } else if path == prefix || path.starts_with(prefix + "/") {
        rel = path.slice(len(prefix), len(path))
      } else {
        continue
      }
      var decoded = url.decode(rel)
      if decoded.contains("..") || decoded.contains("\\") || decoded.contains("\u0000") { return status(403, "forbidden") }
      if decoded == "" || decoded.ends_with("/") { decoded = decoded + entry["index"] }
      var target = entry["dir"] + "/" + decoded
      if ffi.exists(target) {
        var r = file(target, req, entry["max_age"])
        if r["status"] == 200 && len(r.get("body_bytes", [])) == 0 && !decoded.contains(".") { r = file(target + "/" + entry["index"], req, entry["max_age"]) }
        return r
      }
    }
    return null
  }

  # Route one (already normalized) request to a handler; returns the response.
  public sig route_request(req) {
    var path_known = false
    var allowed = []
    var i = 0
    while i < len(this.patterns) {
      let params = match_route(this.patterns[i], req["path"])
      if params != null {
        path_known = true
        let m = this.methods[i]
        if !allowed.contains(m) { allowed.add(m) }
        if m == req["method"] || m == "*" || (req["method"] == "HEAD" && m == "GET") {
          req["params"] = params
          return this.handlers[i](req)
        }
      }
      i = i + 1
    }
    let static_response = this.serve_static(req)
    if static_response != null { return static_response }
    if path_known {
      if req["method"] == "OPTIONS" {
        return {"status": 204, "headers": {"Allow": ", ".join(allowed + ["OPTIONS"])}, "body": ""}
      }
      return {"status": 405, "headers": {"Content-Type": "text/plain; charset=utf-8", "Allow": ", ".join(allowed)}, "body": "method not allowed"}
    }
    if this.not_found_handler != null {
      let nf = this.not_found_handler
      return nf(req)
    }
    return status(404, "not found: " + req["path"])
  }

  # Errors raised by a route become responses *inside* the middleware chain, so security
  # headers, request ids, CORS and logging also apply to 4xx/5xx answers.
  sig guarded_route(req) {
    try {
      return this.route_request(req)
    } catch e {
      return this.error_to_response(req, req, e)
    }
  }

  sig run_chain(index: Int, req) {
    if index >= len(this.middleware) { return this.guarded_route(req) }
    var app_ref = this
    let next = (r) => app_ref.run_chain(index + 1, r)
    return this.middleware[index](req, next)
  }

  sig enrich(req) {
    var full = {}
    for key in req.keys() { full[key] = req[key] }
    full["params"] = {}
    if !full.has("headers") { full["headers"] = {} }
    if !full.has("ip") { full["ip"] = "" }
    if !full.has("body") { full["body"] = "" }
    if !full.has("body_bytes") { full["body_bytes"] = ffi.to_bytes(str(full["body"])) }
    full["query"] = url.parse_query(req.get("query_string", ""))
    full["cookies"] = parse_cookies(str(full["headers"].get("cookie", "")))
    full["json"] = null
    full["form"] = {}
    full["files"] = {}
    let ctype = str(full["headers"].get("content-type", "")).lower()
    if ctype.contains("json") && full["body"] != "" {
      try {
        full["json"] = json.parse(full["body"])
      } catch e {
        abort(400, "invalid JSON body")
      }
    } else if ctype.contains("application/x-www-form-urlencoded") {
      full["form"] = url.parse_query(full["body"])
    } else if ctype.contains("multipart/form-data") {
      let parts = parse_multipart(str(full["headers"].get("content-type", "")), full["body_bytes"])
      full["form"] = parts["fields"]
      full["files"] = parts["files"]
    }
    return full
  }

  # Turn a thrown value into an error response (shared by the guarded router and handle()).
  sig error_to_response(request0, req, e) {
    var request = request0
    var response = null
      var message = "internal error"
      if type_name(e) != "string" { message = e.message }
      var code = 500
      let raw_message = message
      if message.starts_with("web.abort:") {
        let rest = message.slice(10, len(message))
        let colon = rest.find(":")
        code = int(rest.slice(0, colon))
        message = rest.slice(colon + 1, len(rest))
      } else if !this.debug {
        message = "internal server error"
      }
      if request == null { request = req }
      if code >= 500 && this.log_errors {
        let where_ = request != null && request.has("path") ? str(request.get("method", "")) + " " + str(request["path"]) : "?"
        let rid_ = request != null && request.has("id") ? " [" + str(request["id"]) + "]" : ""
        println("ERROR " + where_ + rid_ + ": " + raw_message)
      }
      if this.error_handler != null {
        try {
          let eh = this.error_handler
          response = normalize_response(eh(request, message, code))
        } catch _ {
          response = error_response(request, code, message)
        }
      } else {
        response = error_response(request, code, message)
      }
    return response
  }

  # Run a request dict through parsing, middleware, routing and error handling.
  public sig handle(req) {
    var request = null
    var response = null
    try {
      request = this.enrich(req)
      response = normalize_response(this.run_chain(0, request))
    } catch e {
      response = this.error_to_response(request, req, e)
    }
    return response
  }

  # In-process request for tests and tooling. Returns {status, headers, body, body_bytes, cookies}.
  public sig request(method: String, path: String, body: String = "", headers = {}) {
    var q = ""
    var p = path
    let at = path.find("?")
    if at >= 0 {
      q = path.slice(at + 1, len(path))
      p = path.slice(0, at)
    }
    let r = this.handle({"method": method.upper(), "path": p, "query_string": q, "version": "HTTP/1.1", "headers": lower_headers(headers), "body": body, "body_bytes": ffi.to_bytes(body), "ip": "127.0.0.1:0"})
    var out = {}
    for key in r.keys() { out[key] = r[key] }
    if !out.has("body_bytes") { out["body_bytes"] = ffi.to_bytes(str(out.get("body", ""))) } else { out["body"] = ffi.from_bytes(out["body_bytes"]) }
    if !out.has("headers") { out["headers"] = {} }
    return out
  }

  public sig get(path: String, headers = {}) { return this.request("GET", path, "", headers) }
  public sig post(path: String, body: String = "", headers = {}) { return this.request("POST", path, body, headers) }
  public sig post_json(path: String, value, headers = {}) {
    var h = {"Content-Type": "application/json"}
    for key in headers.keys() { h[key] = headers[key] }
    return this.request("POST", path, json.stringify(value), h)
  }

  # Liveness and readiness probes for load balancers / Kubernetes: GET /healthz -> {"status":"ok"},
  # GET /readyz -> 200 or 503 (set a check with app.ready_check = () => bool).
  public sig health(live_path: String = "/healthz", ready_path: String = "/readyz") {
    var me = this
    this.route("GET", live_path, (req) => json({"status": "ok"}))
    this.route("GET", ready_path, (req) => {
      var ok = true
      if me.ready_check != null {
        let check = me.ready_check
        try { ok = check() } catch _ { ok = false }
      }
      if ok { return json({"status": "ready"}) }
      return json({"status": "unavailable"}, 503)
    })
  }

  # One call for a hardened server: request ids, security headers, gzip and /healthz + /readyz.
  public sig production(csp: String = "", hsts: Bool = false) {
    this.use(request_id())
    this.use(security_headers())
    if csp != "" { this.use(content_security_policy(csp)) }
    if hsts { this.use(hsts_header()) }
    this.use(gzip())
    this.health()
  }

  public sig serve(host: String, port: Int, max_requests: Int = 0, on_ready = null, options = {}) -> Int {
    var app_ref = this
    return net.http_serve(host, port, (req) => app_ref.handle(req), max_requests, on_ready, options)
  }
}

public sig app() -> App {
  return new App()
}

# ---------------------------------------------------------------- middleware
sig with_extra_headers(response, extra) {
  var out = {}
  for key in response.keys() { out[key] = response[key] }
  var headers = {}
  for key in response.get("headers", {}).keys() { headers[key] = response["headers"][key] }
  for key in extra.keys() { headers[key] = extra[key] }
  out["headers"] = headers
  return out
}

# Prints "METHOD /path -> status (N ms)" for each request (or calls sink(line)).
public sig logger(sink = null) {
  return (req, next) => {
    let started = time.now_ms()
    var response = normalize_response(next(req))
    let line = req["method"] + " " + req["path"] + " -> " + str(response.get("status", 200)) + " (" + str(time.now_ms() - started) + " ms)"
    if sink != null { sink(line) } else { println(line) }
    return response
  }
}

# Cross-origin resource sharing. Answers preflight OPTIONS directly.
public sig cors(origin: String = "*", methods: String = "GET, POST, PUT, PATCH, DELETE, OPTIONS", headers: String = "Content-Type, Authorization") {
  return (req, next) => {
    let extra = {"Access-Control-Allow-Origin": origin, "Access-Control-Allow-Methods": methods, "Access-Control-Allow-Headers": headers, "Vary": "Origin"}
    if req["method"] == "OPTIONS" && req["headers"].has("access-control-request-method") {
      return {"status": 204, "headers": extra, "body": ""}
    }
    return with_extra_headers(normalize_response(next(req)), extra)
  }
}

# Sensible defaults against sniffing / framing / referrer leaks.
public sig security_headers() {
  return (req, next) => {
    return with_extra_headers(normalize_response(next(req)), {"X-Content-Type-Options": "nosniff", "X-Frame-Options": "DENY", "Referrer-Policy": "no-referrer", "Cross-Origin-Opener-Policy": "same-origin"})
  }
}

# Content-Security-Policy header on every response, e.g. "default-src 'self'; img-src 'self' data:".
public sig content_security_policy(policy: String) {
  return (req, next) => {
    return with_extra_headers(normalize_response(next(req)), {"Content-Security-Policy": policy})
  }
}

# Strict-Transport-Security: enable only when the site is served over HTTPS (directly or via a TLS proxy).
public sig hsts_header(max_age: Int = 31536000, include_subdomains: Bool = true) {
  var value = "max-age=" + str(max_age)
  if include_subdomains { value = value + "; includeSubDomains" }
  return (req, next) => {
    return with_extra_headers(normalize_response(next(req)), {"Strict-Transport-Security": value})
  }
}

sig compressible(ctype: String) -> Bool {
  let c = ctype.lower()
  return c.starts_with("text/") || c.contains("json") || c.contains("xml") || c.contains("javascript") || c.contains("svg")
}

# gzip responses for clients that send Accept-Encoding: gzip.
public sig gzip(min_size: Int = 256, level: Int = 6) {
  return (req, next) => {
    let response = normalize_response(next(req))
    let accept = str(req["headers"].get("accept-encoding", ""))
    if !accept.contains("gzip") { return response }
    let headers = response.get("headers", {})
    var ctype = ""
    for key in headers.keys() {
      let k = str(key).lower()
      if k == "content-encoding" { return response }
      if k == "content-type" { ctype = str(headers[key]) }
    }
    let status_code = response.get("status", 200)
    if status_code == 204 || status_code == 304 || !compressible(ctype) { return response }
    var payload = response.get("body_bytes", null)
    if payload == null { payload = ffi.to_bytes(str(response.get("body", ""))) }
    if len(payload) < min_size { return response }
    var out = {}
    for key in response.keys() { out[key] = response[key] }
    out["body_bytes"] = zlib.gzip(payload, level)
    out["body"] = ""
    var h = {}
    for key in headers.keys() { h[key] = headers[key] }
    h["Content-Encoding"] = "gzip"
    h["Vary"] = "Accept-Encoding"
    out["headers"] = h
    return out
  }
}

# HTTP Basic authentication against {"user": "password"}.
public sig basic_auth(users, realm: String = "restricted") {
  return (req, next) => {
    let header = str(req["headers"].get("authorization", ""))
    if header.starts_with("Basic ") {
      let decoded = base64.decode_text(header.slice(6, len(header)))
      let colon = decoded.find(":")
      if colon > 0 {
        let name = decoded.slice(0, colon)
        let pass = decoded.slice(colon + 1, len(decoded))
        if users.has(name) && openssl.constant_time_equal(str(users[name]), pass) {
          req["user"] = name
          return next(req)
        }
      }
    }
    return {"status": 401, "headers": {"WWW-Authenticate": "Basic realm=\"" + realm + "\"", "Content-Type": "text/plain; charset=utf-8"}, "body": "authentication required"}
  }
}

# Fixed-window rate limit per client IP: `limit` requests per `window_seconds`.
public sig rate_limit(limit: Int, window_seconds: Int = 60) {
  var hits = {}
  var window = {"start": time.now()}
  return (req, next) => {
    let now = time.now()
    if now - window["start"] >= window_seconds {
      hits.clear()
      window["start"] = now
    }
    var who = str(req.get("ip", ""))
    let colon = who.last_index_of(":")
    if colon > 0 { who = who.slice(0, colon) }
    let count = hits.get(who, 0) + 1
    hits[who] = count
    if count > limit {
      return {"status": 429, "headers": {"Retry-After": str(window_seconds), "Content-Type": "text/plain; charset=utf-8"}, "body": "too many requests"}
    }
    return next(req)
  }
}

# ---------------------------------------------------------------- observability
# Request IDs: keeps an incoming X-Request-ID (if sane) or generates one; exposes it as
# req["id"] and echoes it on the response (and on error responses).
public sig request_id(header: String = "X-Request-ID") {
  return (req, next) => {
    var rid = str(req["headers"].get(header.lower(), ""))
    if rid == "" || len(rid) > 64 || !regex.compile("^[A-Za-z0-9._-]+$").test(rid) { rid = openssl.random_hex(8) }
    req["id"] = rid
    return with_extra_headers(normalize_response(next(req)), {header: rid})
  }
}

# One structured JSON line per request:
# {"ts":..., "id":..., "method":..., "path":..., "status":..., "ms":..., "ip":..., "bytes":...}
# Put it BEFORE request_id() in the middleware order if you want ids in the lines (it reads req["id"]
# after the chain returns, so either order works). Uncaught errors are logged too (status 500).
# `sink(line)` defaults to println; `extra(req, response)` may return a Dict of additional fields.
public sig json_logger(sink = null, extra = null) {
  return (req, next) => {
    let started = time.now_ms()
    var response = null
    var failure = ""
    try {
      response = normalize_response(next(req))
    } catch e {
      failure = e.message
      var code0 = 500
      if failure.starts_with("web.abort:") {
        code0 = int(failure.slice(10, failure.find(":", 10)))
      }
      var line0 = {"ts": time.now(), "level": code0 >= 500 ? "error" : "warn", "id": req.get("id", ""), "method": req["method"], "path": req["path"], "status": code0, "error": failure, "ms": time.now_ms() - started, "ip": req.get("ip", "")}
      if sink != null { sink(json.stringify(line0)) } else { println(json.stringify(line0)) }
      throw e
    }
    var size = 0
    if response.has("body_bytes") { size = len(response["body_bytes"]) } else { size = len(ffi.to_bytes(str(response.get("body", "")))) }
    var entry = {"ts": time.now(), "level": "info", "id": req.get("id", ""), "method": req["method"], "path": req["path"], "status": response.get("status", 200), "ms": time.now_ms() - started, "ip": req.get("ip", ""), "bytes": size}
    if response.get("status", 200) >= 500 { entry["level"] = "error" } else if response.get("status", 200) >= 400 { entry["level"] = "warn" }
    if extra != null {
      let more = extra(req, response)
      for key in more.keys() { entry[key] = more[key] }
    }
    if sink != null { sink(json.stringify(entry)) } else { println(json.stringify(entry)) }
    return response
  }
}
