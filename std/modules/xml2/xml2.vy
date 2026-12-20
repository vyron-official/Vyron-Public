# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package xml2

# xml2 - XML parsing through libxml2, plus a pure-Vyron tree API and writer.
#
#   import xml2
#   var doc = xml2.parse("<cfg v='1'><item id='a'>x</item><item id='b'>y</item></cfg>")
#   println(doc.name, doc.attr("v"))                       # cfg 1
#   for item in doc.all("item") { println(item.attr("id") + "=" + item.text) }
#   println(doc.find("item").text)                        # x
#   var out = xml2.element("note", {"to": "me"}, "hi")
#   out.add_child(xml2.element("b", {}, "bold"))
#   println(out.render(2))
#
# Malformed XML throws RuntimeException("xml2: ..."). Parsed trees are plain
# Element objects (libxml2 memory is released before parse() returns).
# Use `var` (not `let`) for trees you modify.

import ffi
import exception

class XmlApi {
  public var lib: ffi.Library
  public var read_memory: ffi.Func
  public var root: ffi.Func
  public var free_doc: ffi.Func
  public var first_child: ffi.Func
  public var next_sibling: ffi.Func
  public var get_prop: ffi.Func
  public var content: ffi.Func
  public var last_error: ffi.Func
  public var reset_error: ffi.Func

  init() {
    this.lib = ffi.find(["libxml2.so", "libxml2.so.2", "libxml2.so.16", "libxml2.dylib"])
    this.read_memory = this.lib.bind("xmlReadMemory", "ptr(cstr,i32,ptr,ptr,i32)")
    this.root = this.lib.bind("xmlDocGetRootElement", "ptr(ptr)")
    this.free_doc = this.lib.bind("xmlFreeDoc", "void(ptr)")
    this.first_child = this.lib.bind("xmlFirstElementChild", "ptr(ptr)")
    this.next_sibling = this.lib.bind("xmlNextElementSibling", "ptr(ptr)")
    this.get_prop = this.lib.bind("xmlGetProp", "cstr(ptr,cstr)")
    this.content = this.lib.bind("xmlNodeGetContent", "cstr(ptr)")
    this.last_error = this.lib.bind("xmlGetLastError", "ptr()")
    this.reset_error = this.lib.bind("xmlResetLastError", "void()")
  }
}

public sig escape(text: String, attribute: Bool = false) -> String {
  var out = text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
  if attribute { out = out.replace("\"", "&quot;") }
  return out
}

public class Element {
  public var name: String = ""
  public var attrs = {}
  public var children = []
  public var text: String = ""

  init(name: String, attrs = {}, text: String = "") {
    this.name = name
    this.attrs = attrs
    this.text = text
  }

  public sig attr(attribute: String, fallback: Any = null) {
    return this.attrs.get(attribute, fallback)
  }

  public sig set_attr(attribute: String, value) {
    this.attrs[attribute] = str(value)
  }

  public sig add_child(child) {
    this.children.add(child)
  }

  # First direct child with this name, or null.
  public sig child(name: String) {
    for c in this.children {
      if c.name == name { return c }
    }
    return null
  }

  # All direct children (optionally filtered by name).
  public sig all(name: String = "") {
    var out = []
    for c in this.children {
      if name == "" || c.name == name { out.add(c) }
    }
    return out
  }

  # Path lookup like "a/b/c" from this element; null if any step is missing.
  public sig find(path: String) {
    var node = this
    for step in path.split("/") {
      if step == "" { continue }
      let next = node.child(step)
      if next == null { return null }
      node = next
    }
    return node
  }

  # Every descendant (any depth) with this name, document order.
  public sig descendants(name: String) {
    var out = []
    for c in this.children {
      if c.name == name { out.add(c) }
      for d in c.descendants(name) { out.add(d) }
    }
    return out
  }

  public sig render(indent: Int = 0) -> String {
    return write_element(this, indent, 0)
  }
}

public sig element(name: String, attrs = {}, text: String = "") -> Element {
  return new Element(name, attrs, text)
}

sig write_element(e: Element, indent: Int, level: Int) -> String {
  var pad = ""
  var nl = ""
  if indent > 0 {
    pad = " ".repeat(indent * level)
    nl = "\n"
  }
  var open = "<" + e.name
  for key in e.attrs.keys() {
    open = open + " " + str(key) + "=\"" + escape(str(e.attrs[key]), true) + "\""
  }
  if len(e.children) == 0 {
    if e.text == "" { return pad + open + "/>" }
    return pad + open + ">" + escape(e.text) + "</" + e.name + ">"
  }
  var out = pad + open + ">" + nl
  if e.text != "" {
    out = out + " ".repeat(indent * (level + 1)) + escape(e.text) + nl
  }
  for c in e.children {
    out = out + write_element(c, indent, level + 1) + nl
  }
  return out + pad + "</" + e.name + ">"
}

sig convert(api: XmlApi, node: Int) -> Element {
  let p = ffi.sizeof("ptr")
  let name = ffi.cstring(ffi.peek_ptr(node, 2 * p))
  var attrs = {}
  var prop = ffi.peek_ptr(node, 11 * p)
  while prop != 0 {
    let key = ffi.cstring(ffi.peek_ptr(prop, 2 * p))
    let value = api.get_prop.call([node, key])
    if value == null { attrs[key] = "" } else { attrs[key] = value }
    prop = ffi.peek_ptr(prop, 6 * p)
  }
  var e = new Element(name, attrs, "")
  var child = api.first_child.call([node])
  if child == 0 {
    let content = api.content.call([node])
    if content != null { e.text = content.trim() }
    return e
  }
  while child != 0 {
    e.add_child(convert(api, child))
    child = api.next_sibling.call([child])
  }
  return e
}

public sig parse(text: String) -> Element {
  let api = new XmlApi()
  api.reset_error.call([])
  # NOERROR(32) | NOWARNING(64) | NOBLANKS(256) | NONET(2048) | NOCDATA-free
  let doc = api.read_memory.call([text, ffi.byte_length(text), 0, 0, 32 + 64 + 256 + 2048])
  if doc == 0 {
    var message = "not well-formed XML"
    let err = api.last_error.call([])
    if err != 0 {
      let m = ffi.peek_ptr(err, 8)
      if m != 0 { message = ffi.cstring(m).trim() }
    }
    ffi.fail("xml2: " + message)
  }
  let root = api.root.call([doc])
  if root == 0 {
    api.free_doc.call([doc])
    ffi.fail("xml2: document has no root element")
  }
  var tree = convert(api, root)
  api.free_doc.call([doc])
  return tree
}

public sig try_parse(text: String, fallback = null) {
  try {
    return parse(text)
  } catch _ {
    return fallback
  }
}

# Complete document text with an XML declaration.
public sig serialize(root: Element, indent: Int = 2) -> String {
  return "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" + root.render(indent) + "\n"
}
