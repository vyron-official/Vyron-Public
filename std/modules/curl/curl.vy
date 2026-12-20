# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package curl

# curl - HTTP(S), FTP, file:// ... transfers through the staged libcurl.so.
#
#   import curl
#   let r = curl.get("https://example.com", ["Accept: text/html"])
#   println(r.status)            # 200
#   println(r.body)              # response text
#   println(r.header("content-type"))
#   let p = curl.post_json("https://httpbin.org/post", {"name": "vy"})
#   println(p.json()["json"]["name"])
#   curl.download("https://example.com/f.zip", "f.zip")
#
# Network failures throw RuntimeException("curl: <libcurl message>").
# HTTP error statuses (404, 500, ...) do NOT throw; check `r.ok()` / `r.status`.

import ffi
import json
import exception

# --- CURLOPT / CURLINFO numbers (stable libcurl ABI) ---------------------------
const OPT_WRITEDATA: Int = 10001
const OPT_URL: Int = 10002
const OPT_USERPWD: Int = 10005
const OPT_TIMEOUT: Int = 13
const OPT_POSTFIELDSIZE: Int = 60
const OPT_USERAGENT: Int = 10018
const OPT_HTTPHEADER: Int = 10023
const OPT_HEADERDATA: Int = 10029
const OPT_NOBODY: Int = 44
const OPT_FAILONERROR: Int = 45
const OPT_POST: Int = 47
const OPT_FOLLOWLOCATION: Int = 52
const OPT_SSL_VERIFYPEER: Int = 64
const OPT_MAXREDIRS: Int = 68
const OPT_CAINFO: Int = 10065
const OPT_CUSTOMREQUEST: Int = 10036
const OPT_CONNECTTIMEOUT: Int = 78
const OPT_HTTPGET: Int = 80
const OPT_SSL_VERIFYHOST: Int = 81
const OPT_ACCEPT_ENCODING: Int = 10102
const OPT_COPYPOSTFIELDS: Int = 10165
const INFO_RESPONSE_CODE: Int = 2097154
const INFO_CONTENT_TYPE: Int = 1048594

class CurlApi {
  public var lib: ffi.Library
  public var libc: ffi.Library
  public var init_fn: ffi.Func
  public var cleanup: ffi.Func
  public var perform: ffi.Func
  public var set_long: ffi.Func
  public var set_str: ffi.Func
  public var set_ptr: ffi.Func
  public var get_info: ffi.Func
  public var strerror: ffi.Func
  public var slist_append: ffi.Func
  public var slist_free: ffi.Func
  public var tmpfile: ffi.Func
  public var fflush: ffi.Func
  public var fseek: ffi.Func
  public var ftell: ffi.Func
  public var fread: ffi.Func
  public var fclose: ffi.Func
  public var fopen: ffi.Func

  init() {
    this.lib = ffi.find(["libcurl.so", "libcurl.so.4", "libcurl.dylib"])
    this.libc = new ffi.Library(libc_name())
    this.lib.bind("curl_global_init", "i32(i64)").call([3])
    this.init_fn = this.lib.bind("curl_easy_init", "ptr()")
    this.cleanup = this.lib.bind("curl_easy_cleanup", "void(ptr)")
    this.perform = this.lib.bind("curl_easy_perform", "i32(ptr)")
    # curl_easy_setopt is variadic in C; Linux/Android ARM64 and x86-64 pass these
    # fixed-shape calls identically, so one binding per argument shape is safe.
    this.set_long = this.lib.bind("curl_easy_setopt", "i32(ptr,i32,i64)")
    this.set_str = this.lib.bind("curl_easy_setopt", "i32(ptr,i32,cstr)")
    this.set_ptr = this.lib.bind("curl_easy_setopt", "i32(ptr,i32,ptr)")
    this.get_info = this.lib.bind("curl_easy_getinfo", "i32(ptr,i32,ptr)")
    this.strerror = this.lib.bind("curl_easy_strerror", "cstr(i32)")
    this.slist_append = this.lib.bind("curl_slist_append", "ptr(ptr,cstr)")
    this.slist_free = this.lib.bind("curl_slist_free_all", "void(ptr)")
    this.tmpfile = this.libc.bind("tmpfile", "ptr()")
    this.fflush = this.libc.bind("fflush", "i32(ptr)")
    this.fseek = this.libc.bind("fseek", "i32(ptr,i64,i32)")
    this.ftell = this.libc.bind("ftell", "i64(ptr)")
    this.fread = this.libc.bind("fread", "u64(ptr,u64,u64,ptr)")
    this.fclose = this.libc.bind("fclose", "i32(ptr)")
    this.fopen = this.libc.bind("fopen", "ptr(cstr,cstr)")
  }
}

sig libc_name() -> String {
  for name in ["libc.so.6", "libc.so", "libc.dylib", "libSystem.B.dylib"] {
    if ffi.exists("/lib/" + name) || ffi.exists("/lib/x86_64-linux-gnu/" + name) || ffi.exists("/usr/lib/" + name) || ffi.exists("/system/lib64/" + name) || ffi.exists("/apex/com.android.runtime/lib64/bionic/" + name) {
      return name
    }
  }
  return "libc.so.6"
}

public sig version() -> String {
  return new CurlApi().lib.bind("curl_version", "cstr()").call([])
}

# Contents of a FILE* as text, leaving it open.
sig slurp(api: CurlApi, fp: Int) -> String {
  api.fflush.call([fp])
  api.fseek.call([fp, 0, 2])
  let size = api.ftell.call([fp])
  api.fseek.call([fp, 0, 0])
  if size <= 0 { return "" }
  let buffer = new ffi.Buffer(size + 1)
  api.fread.call([buffer.address, 1, size, fp])
  let text = buffer.text()
  buffer.free()
  return text
}

public class Response {
  public var status: Int = 0
  public var body: String = ""
  public var headers_text: String = ""
  public var content_type: String = ""
  public var url: String = ""

  init(status: Int, body: String, headers_text: String, content_type: String, url: String) {
    this.status = status
    this.body = body
    this.headers_text = headers_text
    this.content_type = content_type
    this.url = url
  }

  public sig ok() -> Bool { return this.status >= 200 && this.status < 300 }

  public sig text() -> String { return this.body }

  public sig json() { return json.parse(this.body) }

  # Case-insensitive header lookup (last response block); null if absent.
  public sig header(name: String) {
    let wanted = name.lower() + ":"
    var found = null
    for line in this.headers_text.split("\n") {
      let l = line.trim()
      if l.lower().starts_with(wanted) {
        found = l.slice(len(wanted), len(l)).trim()
      }
    }
    return found
  }
}

# Generic request. method: "GET" "POST" "PUT" "DELETE" "PATCH" "HEAD" ...
# options (Dict, all optional): timeout (s, 30), connect_timeout (s, 10),
# follow (true), max_redirects (10), verify (true), user_agent, user ("name:pass"),
# ca_file, compressed (true).
private native sig __cap_has(kind: String, target: String) -> Bool = "__vyron_builtin_cap_has"
private native sig __cap_require(kind: String, target: String) -> Bool = "__vyron_builtin_cap_require"

# Capability guard. Under a declared/sandbox policy only http(s) URLs to hosts
# granted with `net` are allowed (file://, ftp:// and friends would bypass the
# fs/net grants), and redirects are followed only with a blanket `net` grant.
# Returns whether redirects may be followed.
sig guard_url(url: String) -> Bool {
  # A full access grant is now an explicit opt-in (`--allow=all`). Preserve
  # the legacy full-access curl behavior only when every capability family
  # is granted globally; a broad network grant alone is not full trust.
  if __cap_has("fs.read", "") && __cap_has("fs.write", "") &&
     __cap_has("net", "*") && __cap_has("env", "") &&
     __cap_has("env.write", "") && __cap_has("proc", "") &&
     __cap_has("ffi", "") { return true }
  let parts = url.split("://")
  if len(parts) < 2 {
    ffi.fail("curl: URL needs an http:// or https:// scheme under a capability policy")
  }
  let scheme = parts[0].lower()
  if scheme != "http" && scheme != "https" {
    ffi.fail("curl: only http and https URLs are allowed under a capability policy, not " + scheme + "://")
  }
  var hostport = parts[1].split("/")[0].split("?")[0]
  if hostport.contains("@") {
    let pieces = hostport.split("@")
    hostport = pieces[len(pieces) - 1]
  }
  if !hostport.contains(":") {
    if scheme == "https" { hostport = hostport + ":443" } else { hostport = hostport + ":80" }
  }
  __cap_require("net", hostport)
  return __cap_has("net", "*")
}

public sig request(method: String, url: String, body = null, headers: Any[] = [], options = {}) -> Response {
  let may_follow = guard_url(url)
  let api = new CurlApi()
  let handle = api.init_fn.call([])
  if handle == 0 { ffi.fail("curl: curl_easy_init failed") }
  let out_file = api.tmpfile.call([])
  let head_file = api.tmpfile.call([])
  var slist = 0
  try {
    api.set_str.call([handle, OPT_URL, url])
    api.set_ptr.call([handle, OPT_WRITEDATA, out_file])
    api.set_ptr.call([handle, OPT_HEADERDATA, head_file])
    api.set_long.call([handle, OPT_TIMEOUT, options.get("timeout", 30)])
    api.set_long.call([handle, OPT_CONNECTTIMEOUT, options.get("connect_timeout", 10)])
    var follow = 1
    if options.get("follow", true) == false || !may_follow { follow = 0 }
    api.set_long.call([handle, OPT_FOLLOWLOCATION, follow])
    api.set_long.call([handle, OPT_MAXREDIRS, options.get("max_redirects", 10)])
    if options.get("verify", true) == false {
      api.set_long.call([handle, OPT_SSL_VERIFYPEER, 0])
      api.set_long.call([handle, OPT_SSL_VERIFYHOST, 0])
    }
    if options.has("ca_file") { api.set_str.call([handle, OPT_CAINFO, options["ca_file"]]) }
    api.set_str.call([handle, OPT_USERAGENT, options.get("user_agent", "vyron-curl/0.9")])
    if options.has("user") { api.set_str.call([handle, OPT_USERPWD, options["user"]]) }
    if options.get("compressed", true) { api.set_str.call([handle, OPT_ACCEPT_ENCODING, ""]) }

    let m = method.upper()
    if m == "HEAD" {
      api.set_long.call([handle, OPT_NOBODY, 1])
    } else if m == "GET" {
      api.set_long.call([handle, OPT_HTTPGET, 1])
    } else {
      api.set_str.call([handle, OPT_CUSTOMREQUEST, m])
    }
    if body != null {
      let text = str(body)
      api.set_long.call([handle, OPT_POST, 1])
      api.set_long.call([handle, OPT_POSTFIELDSIZE, ffi.byte_length(text)])
      api.set_str.call([handle, OPT_COPYPOSTFIELDS, text])
      if m == "POST" || m == "GET" {
        # keep the verb implied by POST
        if m == "GET" { api.set_str.call([handle, OPT_CUSTOMREQUEST, "GET"]) }
      }
    }
    for h in headers {
      slist = api.slist_append.call([slist, str(h)])
    }
    if slist != 0 { api.set_ptr.call([handle, OPT_HTTPHEADER, slist]) }

    let rc = api.perform.call([handle])
    if rc != 0 {
      ffi.fail("curl: " + api.strerror.call([rc]) + " (code " + str(rc) + ") for " + url)
    }
    let code = new ffi.Buffer(8)
    api.get_info.call([handle, INFO_RESPONSE_CODE, code.address])
    let status = code.get_u64(0) & 4294967295
    code.free()
    let ctype_ptr = new ffi.Buffer(8)
    api.get_info.call([handle, INFO_CONTENT_TYPE, ctype_ptr.address])
    var content_type = ""
    let ct_raw = ctype_ptr.get_ptr(0)
    if ct_raw != 0 { content_type = ffi.cstring(ct_raw) }
    ctype_ptr.free()
    var response = new Response(status, slurp(api, out_file), slurp(api, head_file), content_type, url)
    api.slist_free.call([slist])
    api.cleanup.call([handle])
    api.fclose.call([out_file])
    api.fclose.call([head_file])
    return response
  } catch e {
    if slist != 0 { api.slist_free.call([slist]) }
    api.cleanup.call([handle])
    api.fclose.call([out_file])
    api.fclose.call([head_file])
    throw e
  }
}

public sig get(url: String, headers: Any[] = [], options = {}) -> Response {
  return request("GET", url, null, headers, options)
}

public sig head(url: String, headers: Any[] = [], options = {}) -> Response {
  return request("HEAD", url, null, headers, options)
}

public sig post(url: String, body: String, headers: Any[] = [], options = {}) -> Response {
  return request("POST", url, body, headers, options)
}

public sig put(url: String, body: String, headers: Any[] = [], options = {}) -> Response {
  return request("PUT", url, body, headers, options)
}

public sig delete(url: String, headers: Any[] = [], options = {}) -> Response {
  return request("DELETE", url, null, headers, options)
}

# POST a Dict/Array as JSON with the right Content-Type.
public sig post_json(url: String, value, headers: Any[] = [], options = {}) -> Response {
  var all = ["Content-Type: application/json", "Accept: application/json"]
  for h in headers { all.add(h) }
  return request("POST", url, json.stringify(value), all, options)
}

public sig get_json(url: String, headers: Any[] = [], options = {}) {
  var all = ["Accept: application/json"]
  for h in headers { all.add(h) }
  let r = request("GET", url, null, all, options)
  if !r.ok() { ffi.fail("curl: HTTP " + str(r.status) + " from " + url) }
  return r.json()
}

# Save a URL to a file. Returns the HTTP status (200 for file://, 0-class for others).
public sig download(url: String, path: String, options = {}) -> Int {
  __cap_require("fs.write", path)
  let r = request("GET", url, null, [], options)
  if r.status >= 400 { ffi.fail("curl: HTTP " + str(r.status) + " from " + url) }
  let api = new CurlApi()
  let fp = api.fopen.call([path, "wb"])
  if fp == 0 { ffi.fail("curl: cannot write '" + path + "'") }
  let write = api.libc.bind("fputs", "i32(cstr,ptr)")
  write.call([r.body, fp])
  api.fclose.call([fp])
  return r.status
}

# Percent-encode text for URLs (RFC 3986 unreserved characters kept).
public sig escape(text: String) -> String {
  let digits = "0123456789ABCDEF"
  let bytes = ffi.to_bytes(text)
  var out = ""
  for b in bytes {
    let keep = (b >= 48 && b <= 57) || (b >= 65 && b <= 90) || (b >= 97 && b <= 122) || b == 45 || b == 46 || b == 95 || b == 126
    if keep {
      out = out + char(b)
    } else {
      out = out + "%" + digits[b >> 4] + digits[b & 15]
    }
  }
  return out
}

# Dict -> "a=1&b=two%20words"
public sig query_string(params) -> String {
  var parts = []
  for key in params.keys() {
    parts.add(escape(str(key)) + "=" + escape(str(params[key])))
  }
  return "&".join(parts)
}
