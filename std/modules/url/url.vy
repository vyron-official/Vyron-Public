# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package url

# url - parse, build, encode and join URLs.
#
#   import url
#   let u = url.parse("https://u:p@example.com:8080/a/b?x=1&y=two%20words#top")
#   println(u["host"], u["port"], u["path"], u["query"]["y"], u["fragment"])
#   println(url.build({"scheme": "https", "host": "e.com", "path": "/p", "query": {"q": "a b"}}))
#   println(url.encode("a b&c"), url.decode("a%20b"))
#   println(url.join("https://e.com/a/b", "../c"))

import ffi

public sig encode(text: String) -> String {
  let digits = "0123456789ABCDEF"
  var out = ""
  for b in ffi.to_bytes(text) {
    let keep = (b >= 48 && b <= 57) || (b >= 65 && b <= 90) || (b >= 97 && b <= 122) || b == 45 || b == 46 || b == 95 || b == 126
    if keep {
      out = out + char(b)
    } else {
      out = out + "%" + digits[b >> 4] + digits[b & 15]
    }
  }
  return out
}

sig nib(c) -> Int {
  if type_name(c) != "char" { return -1 }
  let n = int(c)
  if n >= 48 && n <= 57 { return n - 48 }
  if n >= 97 && n <= 102 { return n - 87 }
  if n >= 65 && n <= 70 { return n - 55 }
  return -1
}

public sig decode(text: String, plus_is_space: Bool = false) -> String {
  var bytes: Int[] = []
  var i = 0
  let n = len(text)
  while i < n {
    let c = text[i]
    if type_name(c) == "char" && int(c) == 37 && i + 2 < n + 0 && nib(text[i + 1]) >= 0 && nib(text[i + 2]) >= 0 {
      bytes.add(nib(text[i + 1]) * 16 + nib(text[i + 2]))
      i = i + 3
    } else if plus_is_space && type_name(c) == "char" && int(c) == 43 {
      bytes.add(32)
      i = i + 1
    } else {
      for b in ffi.to_bytes(str(c)) { bytes.add(b) }
      i = i + 1
    }
  }
  return ffi.from_bytes(bytes)
}

public sig parse_query(query: String) {
  var out = {}
  if query == "" { return out }
  for pair in query.split("&") {
    if pair == "" { continue }
    let k = pair.find("=")
    if k < 0 {
      out[decode(pair, true)] = ""
    } else {
      out[decode(pair.slice(0, k), true)] = decode(pair.slice(k + 1, len(pair)), true)
    }
  }
  return out
}

public sig build_query(params) -> String {
  var parts = []
  for key in params.keys() {
    parts.add(encode(str(key)) + "=" + encode(str(params[key])))
  }
  return "&".join(parts)
}

public sig parse(text: String) {
  var rest = text
  var result = {"scheme": "", "user": "", "host": "", "port": 0, "path": "", "query": {}, "fragment": ""}
  let hash = rest.find("#")
  if hash >= 0 {
    result["fragment"] = rest.slice(hash + 1, len(rest))
    rest = rest.slice(0, hash)
  }
  let q = rest.find("?")
  if q >= 0 {
    result["query"] = parse_query(rest.slice(q + 1, len(rest)))
    rest = rest.slice(0, q)
  }
  let sch = rest.find("://")
  if sch >= 0 {
    result["scheme"] = rest.slice(0, sch).lower()
    rest = rest.slice(sch + 3, len(rest))
    var slash = rest.find("/")
    var authority = rest
    if slash >= 0 {
      authority = rest.slice(0, slash)
      result["path"] = rest.slice(slash, len(rest))
    }
    let at = authority.find("@")
    if at >= 0 {
      result["user"] = authority.slice(0, at)
      authority = authority.slice(at + 1, len(authority))
    }
    let colon = authority.find(":")
    if colon >= 0 && !authority.starts_with("[") {
      result["port"] = int(authority.slice(colon + 1, len(authority)))
      authority = authority.slice(0, colon)
    }
    result["host"] = authority
  } else {
    result["path"] = rest
  }
  return result
}

public sig build(parts) -> String {
  var out = ""
  if parts.get("scheme", "") != "" { out = parts["scheme"] + "://" }
  if parts.get("user", "") != "" { out = out + parts["user"] + "@" }
  out = out + parts.get("host", "")
  if parts.get("port", 0) != 0 { out = out + ":" + str(parts["port"]) }
  out = out + parts.get("path", "")
  let query = parts.get("query", {})
  if len(query.keys()) > 0 { out = out + "?" + build_query(query) }
  if parts.get("fragment", "") != "" { out = out + "#" + parts["fragment"] }
  return out
}

# Resolve `ref` against `base` ("../x", "/abs", "rel", or a full URL).
public sig join(base: String, ref: String) -> String {
  if ref.contains("://") { return ref }
  var b = parse(base)
  if ref.starts_with("/") {
    b["path"] = ref
  } else {
    var dir = b["path"]
    let slash = dir.last_index_of("/")
    if slash >= 0 { dir = dir.slice(0, slash + 1) } else { dir = "/" }
    var segments = []
    for s in (dir + ref).split("/") {
      if s == ".." {
        if len(segments) > 1 { segments.remove(len(segments) - 1) }
      } else if s != "." {
        segments.add(s)
      }
    }
    b["path"] = "/".join(segments)
    if !b["path"].starts_with("/") { b["path"] = "/" + b["path"] }
  }
  b["query"] = {}
  b["fragment"] = ""
  return build(b)
}
