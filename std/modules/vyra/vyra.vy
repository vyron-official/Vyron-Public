# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package vyra

# vyra - build reactive, styled web UIs in Vyron instead of hand-writing HTML/CSS/JS.
#
#   Declarative Compose-style building lives in the vycompose module (it is built on vyra):
#
#     import vycompose
#     vycompose.serve(8080, "Hello", (c) => { c.Text("Hello, World!", "display") })
#
#   Function style (this module):
#
#   import vyra
#   import web
#
#   var app = web.app()
#   sig home(req) {
#     let view = vyra.container([
#       vyra.h1("Counter"),
#       vyra.card("Clicks", [
#         vyra.row([vyra.span(vyra.bind("count")), vyra.button("+1", vyra.inc("count"), "primary")])
#       ])
#     ])
#     return vyra.page("Demo", [vyra.navbar("Demo", [["Home", "/"]]), view], {"state": {"count": 0}})
#   }
#   vyra.mount(app, "/", home)
#   app.serve("127.0.0.1", 8080)
#
# Everything is plain data: a node is a Dict {"tag", "attrs", "kids"}; Strings are escaped
# automatically (use raw() for trusted HTML). Pages ship one small stylesheet (light/dark,
# CSS variables, themeable) and a ~5 KB runtime that keeps the page state (a JSON Dict) in sync
# with bindings, inputs, lists and server calls. No build step, no external files.
#
# Reactivity vocabulary (all declarative, no JS needed):
#   bind("key")                text bound to state            input_bound / checkbox_bound / select_bound
#   show_if(expr, node)        expr: "key", "!key", "n>0", "mode==edit"
#   class_if(node, {expr: cls})
#   each("items", item_node)   repeat per list item; inside use bind("item.name"), bind("@index")
#   actions (on buttons/links/forms): inc dec set toggle copy push remove toggle_item post get
#       navigate, combined with seq([a, b]); post(url, keys, into) sends JSON, merges the reply
#       and sets _busy / _error / _errors (422 field errors from web.validate) in the state.

import json
import web
import math
import hex

# ------------------------------------------------------------------ core
public sig raw(html: String) {
  return {"raw": html}
}

public sig el(tag: String, attrs = {}, kids = []) {
  var children = kids
  if !type_name(kids).starts_with("array") { children = [kids] }
  return {"tag": tag, "attrs": attrs, "kids": children}
}

sig is_list(v) -> Bool { return type_name(v).starts_with("array") }

sig esc(value) -> String { return web.escape(value) }

sig css_text(style) -> String {
  var out = ""
  for key in style.keys() { out = out + str(key) + ":" + str(style[key]) + ";" }
  return out
}

sig attr_text(attrs) -> String {
  var out = ""
  for key in attrs.keys() {
    var v: Any = attrs[key]
    if v == null || v == false { continue }
    if key == "style" && type_name(v) == "dict" { v = css_text(v) }
    if key == "class" && is_list(v) { v = " ".join(attrs[key]) }
    if v == true {
      out = out + " " + key
    } else {
      out = out + " " + key + "=\"" + esc(v) + "\""
    }
  }
  return out
}

sig is_void(tag: String) -> Bool {
  return tag == "input" || tag == "img" || tag == "br" || tag == "hr" || tag == "meta" || tag == "link"
}

# Render a node (or list of nodes / String) to an HTML string.
public sig render(node) -> String {
  if node == null { return "" }
  if is_string(node) { return esc(node) }
  if is_list(node) {
    var out = ""
    for n in node { out = out + render(n) }
    return out
  }
  if type_name(node) == "int" || type_name(node) == "float" || type_name(node) == "bool" { return esc(str(node)) }
  if node.has("raw") { return str(node["raw"]) }
  let tag = str(node["tag"])
  let open = "<" + tag + attr_text(node["attrs"])
  if is_void(tag) { return open + ">" }
  var inner = ""
  for k in node["kids"] { inner = inner + render(k) }
  return open + ">" + inner + "</" + tag + ">"
}

# Copy of `node` with extra attributes merged in (class names are appended).
public sig with_attrs(node, extra) {
  var attrs = {}
  for key in node["attrs"].keys() { attrs[key] = node["attrs"][key] }
  for key in extra.keys() {
    if key == "class" && attrs.has("class") {
      attrs["class"] = str(attrs["class"]) + " " + str(extra[key])
    } else if key == "style" && attrs.has("style") && type_name(attrs["style"]) == "dict" && type_name(extra[key]) == "dict" {
      var merged = {}
      for k in attrs["style"].keys() { merged[k] = attrs["style"][k] }
      for k in extra[key].keys() { merged[k] = extra[key][k] }
      attrs["style"] = merged
    } else {
      attrs[key] = extra[key]
    }
  }
  return {"tag": node["tag"], "attrs": attrs, "kids": node["kids"]}
}

public sig style(node, css) { return with_attrs(node, {"style": css}) }
public sig classes(node, names: String) { return with_attrs(node, {"class": names}) }

# ------------------------------------------------------------------ text & media
public sig h1(content) { return el("h1", {}, content) }
public sig h2(content) { return el("h2", {}, content) }
public sig h3(content) { return el("h3", {}, content) }
public sig p(content) { return el("p", {}, content) }
public sig span(content) { return el("span", {}, content) }
public sig strong(content) { return el("strong", {}, content) }
public sig code(content) { return el("code", {}, content) }
public sig muted(content) { return el("p", {"class": "vy-muted"}, content) }
public sig hr() { return el("hr", {}, []) }
public sig link(href: String, content) { return el("a", {"href": href}, content) }
public sig image(src: String, alt: String = "", attrs = {}) {
  var a = {"src": src, "alt": alt}
  for key in attrs.keys() { a[key] = attrs[key] }
  return el("img", a, [])
}

# ------------------------------------------------------------------ layout
public sig container(kids) { return el("main", {"class": "vy-container vy-stack"}, kids) }
public sig stack(kids, gap: String = "") {
  if gap == "" { return el("div", {"class": "vy-stack"}, kids) }
  return el("div", {"class": "vy-stack", "style": {"--vy-gap": gap}}, kids)
}
public sig row(kids, gap: String = "") {
  if gap == "" { return el("div", {"class": "vy-row"}, kids) }
  return el("div", {"class": "vy-row", "style": {"--vy-gap": gap}}, kids)
}
public sig grid(columns: Int, kids) { return el("div", {"class": "vy-grid", "style": {"--cols": str(columns)}}, kids) }
public sig spacer() { return el("div", {"class": "vy-grow"}, []) }
public sig card(title: String, kids) {
  var children = kids
  if !is_list(kids) { children = [kids] }
  if title == "" { return el("section", {"class": "vy-card"}, children) }
  return el("section", {"class": "vy-card"}, [h3(title)] + children)
}
# links: [[label, href], ...]  (see appbar() for options)
public sig navbar(brand: String, links, opts = {}) { return appbar(brand, links, opts) }
public sig badge(content, kind: String = "") { return el("span", {"class": "vy-badge " + kind}, content) }
public sig alert(content, kind: String = "") { return el("div", {"class": "vy-alert " + kind, "role": "alert"}, content) }

public sig bullets(items, ordered: Bool = false) {
  var kids = []
  for i in items { kids.add(el("li", {}, i)) }
  return el(ordered ? "ol" : "ul", {"class": "vy-list"}, kids)
}

# headers: ["Name", "Age"], rows: [["Ann", 5], ...] (cells may be nodes)
public sig table(headers, rows) {
  var head = []
  for h in headers { head.add(el("th", {}, h)) }
  var body = []
  for r in rows {
    var cells = []
    for c in r { cells.add(el("td", {}, c)) }
    body.add(el("tr", {}, cells))
  }
  return el("table", {"class": "vy-table"}, [el("thead", {}, [el("tr", {}, head)]), el("tbody", {}, body)])
}

# ------------------------------------------------------------------ actions
public sig inc(key: String, by: Int = 1) { return {"op": "inc", "key": key, "by": by} }
public sig dec(key: String, by: Int = 1) { return {"op": "inc", "key": key, "by": 0 - by} }
sig op_set(key: String, value) { return {"op": "set", "key": key, "value": value} }
public sig set(key: String, value) { return op_set(key, value) }
public sig toggle(key: String) { return {"op": "toggle", "key": key} }
public sig copy(key: String, from_key: String) { return {"op": "copy", "key": key, "from": from_key} }
# push state[from_key] onto list `key` (as {as_field: value} when as_field is given), then clear the source
public sig push(key: String, from_key: String, as_field: String = "", extra = {}) {
  return {"op": "push", "key": key, "from": from_key, "as": as_field, "extra": extra, "clear": true, "skip_empty": true}
}
public sig remove(key: String) { return {"op": "remove", "key": key} }
public sig toggle_item(key: String, field: String) { return {"op": "toggle_item", "key": key, "field": field} }
# POST the listed state keys as JSON to `url`; merge the JSON reply into state (or into `into`).
public sig post(url: String, send, into: String = "", then = null) {
  return {"op": "post", "url": url, "send": send, "into": into, "then": then}
}
public sig get_json(url: String, into: String = "") { return {"op": "get", "url": url, "into": into} }
public sig navigate(url: String) { return {"op": "navigate", "url": url} }
public sig seq(actions) { return actions }


# ------------------------------------------------------------------ interactive widgets
public sig bind(key: String) { return el("span", {"data-bind": key}, []) }

# button(label, action, variant) - variant: "", "primary", "danger", "ghost"
public sig button(label, action = null, variant: String = "", attrs = {}) {
  var a = {"class": "vy-btn " + variant, "type": "button"}
  if action != null { a["data-on-click"] = json.stringify(action) }
  for key in attrs.keys() { a[key] = attrs[key] }
  return el("button", a, label)
}

public sig action_link(label, action, attrs = {}) {
  var a = {"href": "#", "data-on-click": json.stringify(action)}
  for key in attrs.keys() { a[key] = attrs[key] }
  return el("a", a, label)
}

public sig disabled_if(node, expr: String) { return with_attrs(node, {"data-disabled": expr}) }
public sig show_if(expr: String, node) { return with_attrs(node, {"data-show": expr}) }
public sig class_if(node, rules) { return with_attrs(node, {"data-class": json.stringify(rules)}) }

# Repeat `item_node` for each element of the state list `key`.
public sig each(key: String, item_node, empty_text: String = "") {
  return el("div", {"data-each": key, "data-empty": empty_text, "class": "vy-stack"}, [el("template", {}, [item_node])])
}

sig field_wrap(name: String, label: String, control, hint: String = "") {
  var kids = []
  if label != "" { kids.add(el("label", {"for": "f-" + name}, label)) }
  kids.add(control)
  if hint != "" { kids.add(el("small", {"class": "vy-muted"}, hint)) }
  kids.add(el("div", {"class": "vy-error vy-hidden", "data-show": "_errors." + name, "data-bind": "_errors." + name}, []))
  return el("div", {"class": "vy-field"}, kids)
}

# Two-way bound text input: opts {type, placeholder, hint, attrs}
public sig input_bound(key: String, label: String = "", opts = {}) {
  var a = {"class": "vy-input", "id": "f-" + key, "name": key, "type": opts.get("type", "text"), "data-model": key}
  if opts.has("placeholder") { a["placeholder"] = opts["placeholder"] }
  return field_wrap(key, label, el("input", a, []), opts.get("hint", ""))
}
public sig checkbox_bound(key: String, label: String) {
  return el("label", {"class": "vy-row"}, [el("input", {"type": "checkbox", "data-model": key, "name": key}, []), label])
}
# options: ["a", "b"] or [["value", "Label"], ...]
public sig select_bound(key: String, label: String, options) {
  var opts = []
  for o in options {
    if is_list(o) { opts.add(el("option", {"value": o[0]}, o[1])) } else { opts.add(el("option", {"value": o}, o)) }
  }
  return field_wrap(key, label, el("select", {"class": "vy-input", "id": "f-" + key, "data-model": key, "name": key}, opts))
}

# ------------------------------------------------------------------ server-rendered forms
# opts: {"type", "value", "placeholder", "required", "hint", "error"}
public sig field(name: String, label: String, opts = {}) {
  var a = {"class": "vy-input", "id": "f-" + name, "name": name, "type": opts.get("type", "text")}
  if opts.has("value") { a["value"] = str(opts["value"]) }
  if opts.has("placeholder") { a["placeholder"] = opts["placeholder"] }
  if opts.get("required", false) { a["required"] = true }
  var kids = []
  if label != "" { kids.add(el("label", {"for": "f-" + name}, label)) }
  kids.add(el("input", a, []))
  if opts.has("hint") { kids.add(el("small", {"class": "vy-muted"}, opts["hint"])) }
  if opts.has("error") { kids.add(el("div", {"class": "vy-error"}, opts["error"])) }
  return el("div", {"class": "vy-field"}, kids)
}
public sig textarea(name: String, label: String, value: String = "", rows: Int = 4) {
  return el("div", {"class": "vy-field"}, [el("label", {"for": "f-" + name}, label), el("textarea", {"class": "vy-input", "id": "f-" + name, "name": name, "rows": str(rows)}, value)])
}
public sig select(name: String, label: String, options, selected: String = "") {
  var opts = []
  for o in options {
    var v = o
    var l = o
    if is_list(o) {
      v = o[0]
      l = o[1]
    }
    opts.add(el("option", {"value": v, "selected": str(v) == selected}, l))
  }
  return el("div", {"class": "vy-field"}, [el("label", {"for": "f-" + name}, label), el("select", {"class": "vy-input", "id": "f-" + name, "name": name}, opts)])
}
public sig hidden(name: String, value: String) { return el("input", {"type": "hidden", "name": name, "value": value}, []) }
public sig csrf_field(token: String) { return hidden("_csrf", token) }
public sig submit(label: String = "Save", variant: String = "primary") { return el("button", {"class": "vy-btn " + variant, "type": "submit"}, label) }
# novalidate: skip the browser's built-in checks so the SERVER's validation messages are shown.
public sig form(action: String, kids, method: String = "post", novalidate: Bool = false) {
  return el("form", {"action": action, "method": method, "class": "vy-stack", "novalidate": novalidate}, kids)
}
# A form submitted via fetch: POSTs `send` state keys, merges the reply (field errors land in _errors).
public sig form_bound(kids, action) {
  return el("form", {"class": "vy-stack", "data-on-submit": json.stringify(action)}, kids)
}
public sig error_banner() { return show_if("_error", el("div", {"class": "vy-alert danger", "data-bind": "_error"}, [])) }

# ------------------------------------------------------------------ Color
# A color value: rgba numbers, or a CSS token such as var(--vy-accent) (theme-aware).
# Every operation works for both: tokens use CSS color-mix(), so they stay live when the theme changes.
public class Color {
  public var r: Int = 0
  public var g: Int = 0
  public var b: Int = 0
  public var a: Float = 1.0
  public var token: String = ""

  init(r: Int = 0, g: Int = 0, b: Int = 0, a: Float = 1.0, token: String = "") {
    this.r = r
    this.g = g
    this.b = b
    this.a = a
    this.token = token
  }

  public sig is_token() -> Bool { return this.token != "" }

  # Same color with another opacity (0.0 .. 1.0).
  public sig alpha(a: Float) -> Color {
    if this.token != "" {
      return new Color(0, 0, 0, 1.0, "color-mix(in srgb," + this.token + " " + str(math.floor(a * 100)) + "%,transparent)")
    }
    return new Color(this.r, this.g, this.b, a)
  }

  # Blend toward `other` by t (0 = this, 1 = other).
  public sig mix(other: Color, t: Float) -> Color {
    if this.token != "" || other.token != "" {
      let pt = math.floor(t * 100)
      return new Color(0, 0, 0, 1.0, "color-mix(in srgb," + other.css() + " " + str(pt) + "%," + this.css() + ")")
    }
    return new Color(
      clamp255(this.r + (other.r - this.r) * t),
      clamp255(this.g + (other.g - this.g) * t),
      clamp255(this.b + (other.b - this.b) * t),
      this.a + (other.a - this.a) * t)
  }

  public sig lighten(t: Float = 0.2) -> Color { return this.mix(new Color(255, 255, 255), t) }
  public sig darken(t: Float = 0.2) -> Color { return this.mix(new Color(0, 0, 0), t) }

  # 0.0 (black) .. 1.0 (white): used to pick readable text.
  public sig luminance() -> Float {
    return (0.299 * this.r + 0.587 * this.g + 0.114 * this.b) / 255.0
  }

  # Readable text color for use on top of this color.
  public sig on_color() -> Color {
    if this.token != "" { return new Color(255, 255, 255) }
    if this.luminance() > 0.62 { return new Color(11, 15, 26) }
    return new Color(255, 255, 255)
  }

  public sig hex() -> String {
    return "#" + hex.int_to_hex(this.r, 2) + hex.int_to_hex(this.g, 2) + hex.int_to_hex(this.b, 2)
  }

  public sig css() -> String {
    if this.token != "" { return this.token }
    if this.a >= 1.0 { return this.hex() }
    return "rgba(" + str(this.r) + "," + str(this.g) + "," + str(this.b) + "," + str(this.a) + ")"
  }

  public sig to_string(indent: Int = 0) -> String { return this.css() }
}

sig clamp255(v) -> Int {
  var n = math.floor(v + 0.5)
  if n < 0 { n = 0 }
  if n > 255 { n = 255 }
  return n
}

sig hex_digit_pair(s: String, i: Int) -> Int { return hex.hex_to_int(s.slice(i, i + 2)) }

# color("#6366f1"), color("#fff"), color("#6366f180"), color("var(--vy-accent)"), color("tomato").
# Anything that is not hex is kept as a raw CSS color / token.
public sig color(value) -> Color {
  if type_name(value) == "Color" || type_name(value).ends_with(".Color") { return value }
  let s = str(value).trim()
  if s.starts_with("#") {
    var h = s.slice(1, len(s))
    if len(h) == 3 || len(h) == 4 {
      var full = ""
      for ch in h { full = full + str(ch) + str(ch) }
      h = full
    }
    if len(h) == 6 { return new Color(hex_digit_pair(h, 0), hex_digit_pair(h, 2), hex_digit_pair(h, 4)) }
    if len(h) == 8 {
      let a = hex_digit_pair(h, 6) / 255.0
      return new Color(hex_digit_pair(h, 0), hex_digit_pair(h, 2), hex_digit_pair(h, 4), a)
    }
  }
  return new Color(0, 0, 0, 1.0, s)
}

public sig rgb(r: Int, g: Int, b: Int, a: Float = 1.0) -> Color { return new Color(clamp255(r), clamp255(g), clamp255(b), a) }

# h 0..360, s and l 0..1
public sig hsl(h, s: Float, l: Float, a: Float = 1.0) -> Color {
  let hn = h - 360 * math.floor(h / 360.0)
  let hh = hn / 60.0
  let c = (1.0 - math.abs(2.0 * l - 1.0)) * s
  let x = c * (1.0 - math.abs((hh - 2 * math.floor(hh / 2.0)) - 1.0))
  var r = 0.0
  var g = 0.0
  var b = 0.0
  if hh < 1 { r = c
    g = x } else if hh < 2 { r = x
    g = c } else if hh < 3 { g = c
    b = x } else if hh < 4 { g = x
    b = c } else if hh < 5 { r = x
    b = c } else { r = c
    b = x }
  let m = l - c / 2.0
  return new Color(clamp255((r + m) * 255), clamp255((g + m) * 255), clamp255((b + m) * 255), a)
}

# A CSS theme token as a Color, e.g. token("accent") -> var(--vy-accent)
public sig token(name: String) -> Color { return new Color(0, 0, 0, 1.0, "var(--vy-" + name + ")") }

# ------------------------------------------------------------------ themes
let PRESETS = {
  "indigo": "#6366f1", "violet": "#8b5cf6", "blue": "#3b82f6", "sky": "#0ea5e9", "teal": "#14b8a6",
  "emerald": "#10b981", "green": "#22c55e", "amber": "#f59e0b", "orange": "#f97316", "rose": "#f43f5e",
  "pink": "#ec4899", "slate": "#475569"
}

public sig preset_names() { return PRESETS.keys() }

# A theme Dict from one seed color (preset name, "#hex" or Color). Pass it to page(..., {"theme": ...}),
# Site.theme(...) or vycompose App.theme(...). Light and dark accents and readable button text are derived.
#   vyra.theme("emerald")   vyra.theme("#0ea5e9", {"radius": "6px", "font": "Georgia, serif"})
public sig theme(seed, extra = {}) {
  var base = seed
  if is_string(seed) && PRESETS.has(seed) { base = PRESETS[seed] }
  let c = color(base)
  var out: Dict = {"accent": c.hex(), "accent-text": c.on_color().hex()}
  let d = c.lighten(0.28)
  var dark: Dict = {"accent": d.hex(), "accent-text": d.on_color().hex()}
  for key in extra.keys() {
    if key == "dark" {
      for k2 in extra[key].keys() { dark[k2] = extra[key][k2] }
    } else {
      out[key] = extra[key]
    }
  }
  out["dark"] = dark
  return out
}

# ------------------------------------------------------------------ icons
let ICONS = {
  "home": ["M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z", "M9 22V12h6v10"],
  "menu": ["M3 12h18", "M3 6h18", "M3 18h18"],
  "search": ["c:11,11,8", "M21 21l-4.35-4.35"],
  "user": ["M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2", "c:12,7,4"],
  "sliders": ["M4 21v-7", "M4 10V3", "M12 21v-9", "M12 8V3", "M20 21v-5", "M20 12V3", "M1 14h6", "M9 8h6", "M17 16h6"],
  "heart": ["M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z"],
  "star": ["M12 2l3.09 6.26L22 9.27l-5 4.87 1.18 6.88L12 17.77l-6.18 3.25L7 14.14 2 9.27l6.91-1.01z"],
  "check": ["M20 6L9 17l-5-5"],
  "x": ["M18 6L6 18", "M6 6l12 12"],
  "plus": ["M12 5v14", "M5 12h14"],
  "minus": ["M5 12h14"],
  "arrow-right": ["M5 12h14", "M12 5l7 7-7 7"],
  "arrow-left": ["M19 12H5", "M12 19l-7-7 7-7"],
  "chevron-down": ["M6 9l6 6 6-6"],
  "chevron-up": ["M18 15l-6-6-6 6"],
  "chevron-right": ["M9 18l6-6-6-6"],
  "mail": ["M4 4h16a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z", "M22 6l-10 7L2 6"],
  "bell": ["M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9", "M13.73 21a2 2 0 0 1-3.46 0"],
  "sun": ["c:12,12,5", "M12 1v2", "M12 21v2", "M4.22 4.22l1.42 1.42", "M18.36 18.36l1.42 1.42", "M1 12h2", "M21 12h2", "M4.22 19.78l1.42-1.42", "M18.36 5.64l1.42-1.42"],
  "moon": ["M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"],
  "trash": ["M3 6h18", "M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6", "M10 11v6", "M14 11v6", "M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2"],
  "edit": ["M12 20h9", "M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"],
  "download": ["M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4", "M7 10l5 5 5-5", "M12 15V3"],
  "upload": ["M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4", "M17 8l-5-5-5 5", "M12 3v12"],
  "link": ["M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71", "M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"],
  "info": ["c:12,12,10", "M12 16v-4", "M12 8h.01"],
  "alert": ["M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z", "M12 9v4", "M12 17h.01"],
  "play": ["M5 3l14 9-14 9V3z"],
  "globe": ["c:12,12,10", "M2 12h20", "M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"],
  "code": ["M16 18l6-6-6-6", "M8 6l-6 6 6 6"],
  "zap": ["M13 2L3 14h9l-1 8 10-12h-9l1-8z"],
  "shield": ["M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"],
  "layers": ["M12 2L2 7l10 5 10-5-10-5z", "M2 17l10 5 10-5", "M2 12l10 5 10-5"],
  "lock": ["r:3,11,18,11,2", "M7 11V7a5 5 0 0 1 10 0v4"],
  "calendar": ["r:3,4,18,18,2", "M16 2v4", "M8 2v4", "M3 10h18"],
  "clock": ["c:12,12,10", "M12 6v6l4 2"],
  "copy": ["r:9,9,13,13,2", "M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"],
  "cloud": ["M18 10h-1.26A8 8 0 1 0 9 20h9a5 5 0 0 0 0-10z"],
  "list": ["M8 6h13", "M8 12h13", "M8 18h13", "M3 6h.01", "M3 12h.01", "M3 18h.01"],
  "grid": ["r:3,3,7,7,1", "r:14,3,7,7,1", "r:14,14,7,7,1", "r:3,14,7,7,1"],
  "filter": ["M22 3H2l8 9.46V19l4 2v-8.54L22 3z"],
  "eye": ["M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z", "c:12,12,3"],
  "terminal": ["M4 17l6-6-6-6", "M12 19h8"],
  "log-out": ["M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4", "M16 17l5-5-5-5", "M21 12H9"],
  "external": ["M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6", "M15 3h6v6", "M10 14L21 3"],
  "more": ["c:12,12,1", "c:19,12,1", "c:5,12,1"],
  "package": ["M16.5 9.4L7.5 4.21", "M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z", "M3.27 6.96L12 12.01l8.73-5.05", "M12 22.08V12"],
  "smartphone": ["r:5,2,14,20,2", "M12 18h.01"],
  "palette": ["c:13.5,6.5,.5", "c:17.5,10.5,.5", "c:8.5,7.5,.5", "c:6.5,12.5,.5", "M12 2C6.5 2 2 6.5 2 12s4.5 10 10 10c.93 0 1.5-.67 1.5-1.5 0-.39-.15-.74-.39-1.04-.23-.29-.38-.63-.38-1.02 0-.83.67-1.5 1.5-1.5H16c3.31 0 6-2.69 6-6 0-4.96-4.49-9-10-9z"]
}

public sig icon_names() { return ICONS.keys() }

# icon("heart"), icon("zap", 32): inline SVG that takes the current text color.
public sig icon(name: String, size = "") {
  var shapes = []
  let spec = ICONS.get(name, ICONS["info"])
  for s in spec {
    if s.starts_with("c:") {
      let p = s.slice(2, len(s)).split(",")
      shapes.add(el("circle", {"cx": p[0], "cy": p[1], "r": p[2]}, []))
    } else if s.starts_with("r:") {
      let p = s.slice(2, len(s)).split(",")
      shapes.add(el("rect", {"x": p[0], "y": p[1], "width": p[2], "height": p[3], "rx": p[4]}, []))
    } else {
      shapes.add(el("path", {"d": s}, []))
    }
  }
  var attrs: Dict = {"class": "vy-ico", "viewBox": "0 0 24 24", "aria-hidden": "true"}
  if str(size) != "" { attrs["style"] = {"width": px(size), "height": px(size)} }
  return el("svg", attrs, shapes)
}

public sig px(v) -> String {
  let t = type_name(v)
  if t == "int" || t == "float" { return str(v) + "px" }
  return str(v)
}

public sig iconbox(name: String) { return el("span", {"class": "vy-iconbox"}, [icon(name)]) }

# ------------------------------------------------------------------ components
public sig kbd(content) { return el("kbd", {}, content) }
public sig code_block(text: String) { return el("pre", {"class": "vy-pre"}, [el("code", {}, text)]) }

public sig avatar(label: String = "", src: String = "", size = 40) {
  var attrs = {"class": "vy-avatar", "style": {"--s": px(size)}}
  if src != "" { return el("span", attrs, [image(src, label)]) }
  var initials = ""
  var parts = label.trim().split(" ")
  for part in parts {
    if len(part) > 0 && len(initials) < 2 { initials = initials + part.slice(0, 1).upper() }
  }
  attrs["title"] = label
  return el("span", attrs, initials)
}
public sig avatar_group(items) { return el("div", {"class": "vy-avatars"}, items) }

public sig chip(label, action = null, selected: String = "") {
  var a = {"class": "vy-chip", "type": "button"}
  if action != null { a["data-on-click"] = json.stringify(action) }
  if selected != "" {
    var rule = {}
    rule[selected] = "selected"
    a["data-class"] = json.stringify(rule)
  }
  return el("button", a, label)
}

public sig switch_bound(key: String, label: String = "") {
  return el("label", {"class": "vy-switch"}, [
    el("input", {"type": "checkbox", "role": "switch", "data-model": key, "name": key}, []),
    el("span", {"class": "vy-track"}, []),
    el("span", {}, label)])
}

public sig slider_bound(key: String, label: String = "", low = 0, high = 100, step = 1) {
  var kids = []
  if label != "" { kids.add(el("label", {"for": "f-" + key}, [el("span", {}, label + ": "), bind(key)])) }
  kids.add(el("input", {"class": "vy-range", "type": "range", "id": "f-" + key, "name": key, "min": str(low), "max": str(high), "step": str(step), "data-model": key}, []))
  return el("div", {"class": "vy-field"}, kids)
}

# options: ["a", "b"] or [["value", "Label"], ...]
public sig radio_bound(key: String, label: String, options) {
  var kids = []
  for o in options {
    var v = o
    var l = o
    if is_list(o) {
      v = o[0]
      l = o[1]
    }
    kids.add(el("label", {}, [el("input", {"type": "radio", "name": key, "value": str(v), "data-model": key}, []), el("span", {}, l)]))
  }
  var group = el("div", {"class": "vy-radio", "role": "radiogroup"}, kids)
  if label == "" { return group }
  return el("div", {"class": "vy-field"}, [el("label", {}, label), group])
}

public sig search_bound(key: String, placeholder: String = "Search") {
  return el("div", {"class": "vy-search"}, [icon("search"), el("input", {"class": "vy-input", "type": "search", "placeholder": placeholder, "name": key, "data-model": key, "aria-label": placeholder}, [])])
}

# value: a number 0..100, or the name of a state key holding one.
public sig progress(value) {
  var bar = el("span", {}, [])
  if type_name(value) == "int" || type_name(value) == "float" {
    bar = el("span", {"style": {"width": str(value) + "%"}}, [])
  } else {
    bar = el("span", {"data-width": str(value)}, [])
  }
  return el("div", {"class": "vy-progress", "role": "progressbar"}, [bar])
}
public sig spinner() { return el("span", {"class": "vy-spinner", "role": "status", "aria-label": "Loading"}, []) }
public sig skeleton(width = "100%", height = "1rem") {
  return el("div", {"class": "vy-skeleton", "style": {"width": px(width), "height": px(height)}}, [])
}

# Tabs bound to a state key (default 0). labels: ["A", "B"], panels: [node, node]. variant: "" or "pills".
public sig tabs(key: String, labels, panels, variant: String = "") {
  var heads = []
  var bodies = []
  var i = 0
  for l in labels {
    var rule = {}
    rule[key + "==" + str(i)] = "active"
    heads.add(el("button", {"class": "vy-tab", "type": "button", "role": "tab", "data-on-click": json.stringify(op_set(key, i)), "data-class": json.stringify(rule)}, l))
    i = i + 1
  }
  i = 0
  for p in panels {
    bodies.add(show_if(key + "==" + str(i), el("div", {"class": "vy-stack vy-anim-fade", "role": "tabpanel"}, [p])))
    i = i + 1
  }
  return el("div", {"class": "vy-stack"}, [el("div", {"class": "vy-tabs " + variant, "role": "tablist"}, heads)] + bodies)
}

# items: [[title, content], ...]. Native <details>, works without JS.
public sig accordion(items, open_first: Bool = false) {
  var kids = []
  var i = 0
  for it in items {
    kids.add(el("details", {"class": "vy-acc", "open": open_first && i == 0}, [el("summary", {}, it[0]), el("div", {"class": "vy-acc-body"}, it[1])]))
    i = i + 1
  }
  return el("div", {}, kids)
}

# A modal dialog shown while state[key] is true. Open with set(key, true); close with close_button(key).
public sig dialog(key: String, title: String, kids, actions = []) {
  var inner = []
  if title != "" { inner.add(h3(title)) }
  inner = inner + (is_list(kids) ? kids : [kids])
  if len(actions) > 0 { inner.add(el("div", {"class": "vy-actions"}, actions)) }
  return el("div", {"class": "vy-overlay vy-hidden", "data-show": key, "data-dismiss": key},
    [el("div", {"class": "vy-dialog", "role": "dialog", "aria-modal": "true"}, inner)])
}
public sig close_button(key: String, label: String = "Close", variant: String = "ghost") {
  return button(label, op_set(key, false), variant)
}

# Action: show a toast. kind: "", "ok", "danger".
public sig toast(message: String, kind: String = "", ms: Int = 3200) {
  return {"op": "toast", "message": message, "kind": kind, "ms": ms}
}
public sig set_theme(mode: String = "toggle") { return {"op": "theme", "value": mode} }
public sig clipboard(text: String) { return {"op": "clipboard", "value": text} }
public sig scroll_to(selector: String) { return {"op": "scroll", "to": selector} }

public sig theme_toggle() {
  return el("button", {"class": "vy-btn ghost icon", "type": "button", "aria-label": "Toggle dark mode", "data-tip": "Theme", "data-on-click": json.stringify(set_theme("toggle"))}, [icon("moon")])
}

# opts: eyebrow, highlight (gradient words appended to the title), align ("left"), kids (extra nodes under the actions)
public sig hero(title: String, subtitle: String = "", actions = [], opts = {}) {
  var inner = []
  if opts.has("eyebrow") { inner.add(el("span", {"class": "vy-badge primary"}, opts["eyebrow"])) }
  var heading = [title]
  if opts.has("highlight") { heading = [title + " ", el("span", {"class": "vy-gradient-text"}, opts["highlight"])] }
  inner.add(el("h1", {"class": "vy-display"}, heading))
  if subtitle != "" { inner.add(el("p", {"class": "vy-lead"}, subtitle)) }
  if len(actions) > 0 { inner.add(el("div", {"class": "vy-row"}, actions)) }
  for k in opts.get("kids", []) { inner.add(k) }
  var cls = "vy-hero"
  if opts.get("align", "") == "left" { cls = cls + " left" }
  return el("header", {"class": cls}, [el("div", {"class": "vy-hero-in"}, inner)])
}

# links: [[label, href], ...]
public sig footer(text: String, links = []) {
  var items = []
  for l in links { items.add(el("a", {"href": l[1]}, l[0])) }
  return el("footer", {"class": "vy-footer"}, [el("div", {"class": "vy-footer-in"}, [el("span", {}, text), el("div", {"class": "vy-row"}, items)])])
}

# delta: "+12%" (green) or "-3%" (red) or "".
public sig stat(label: String, value, delta: String = "") {
  var kids = [el("span", {"class": "vy-stat-l"}, label), el("span", {"class": "vy-stat-v"}, value)]
  if delta != "" { kids.add(el("span", {"class": "vy-delta " + (delta.starts_with("-") ? "down" : "up")}, delta)) }
  return el("div", {"class": "vy-stat"}, kids)
}

# items: [["Home", "/"], ["Docs", "/docs"], ["Current"]]  (last one has no link)
public sig breadcrumb(items) {
  var kids = []
  var i = 0
  for it in items {
    if i > 0 { kids.add(icon("chevron-right", 14)) }
    if len(it) > 1 && i < len(items) - 1 { kids.add(el("a", {"href": it[1]}, it[0])) } else { kids.add(el("span", {"class": "cur"}, it[0])) }
    i = i + 1
  }
  return el("nav", {"class": "vy-crumbs", "aria-label": "Breadcrumb"}, kids)
}

# A row for list screens: leading node, title + subtitle, trailing node.
public sig list_item(title, subtitle = "", leading = null, trailing = null, action = null) {
  var kids = []
  if leading != null { kids.add(leading) }
  var main = [el("strong", {}, title)]
  if str(subtitle) != "" { main.add(el("span", {"class": "vy-li-sub"}, subtitle)) }
  kids.add(el("div", {"class": "vy-li-main"}, main))
  if trailing != null { kids.add(trailing) }
  var attrs: Dict = {"class": "vy-li"}
  if action != null {
    attrs["data-on-click"] = json.stringify(action)
    attrs["style"] = {"cursor": "pointer"}
  }
  return el("div", attrs, kids)
}
public sig list_box(items) { return el("div", {"class": "vy-lis"}, items) }

public sig callout(title: String, text: String, actions = []) {
  var kids = [el("h2", {}, title), el("p", {"class": "vy-lead"}, text)]
  if len(actions) > 0 { kids.add(el("div", {"class": "vy-row"}, actions)) }
  return el("section", {"class": "vy-callout"}, kids)
}

public sig tooltip(node, text: String) { return with_attrs(node, {"data-tip": text}) }
public sig reveal(node) { return with_attrs(node, {"class": "vy-reveal"}) }

# Top app bar. opts: logo (Bool, default true), active (href to highlight), extras (nodes at the right), theme_toggle (Bool, default true)
public sig appbar(brand: String, links = [], opts = {}) {
  var brand_kids = []
  if opts.get("logo", true) { brand_kids.add(el("span", {"class": "vy-logo"}, [])) }
  brand_kids.add(el("span", {}, brand))
  var items = []
  for l in links {
    var cls = ""
    if opts.get("active", "") == l[1] { cls = "active" }
    items.add(el("a", {"href": l[1], "class": cls}, l[0]))
  }
  var end = []
  for x in opts.get("extras", []) { end.add(x) }
  if opts.get("theme_toggle", true) { end.add(theme_toggle()) }
  if len(links) > 0 {
    end.add(el("button", {"class": "vy-btn ghost icon vy-burger", "type": "button", "aria-label": "Menu", "data-on-click": json.stringify(toggle("_nav"))}, [icon("menu")]))
  }
  return el("nav", {"class": "vy-nav"}, [el("div", {"class": "vy-nav-in"}, [
    el("a", {"class": "vy-brand", "href": opts.get("href", "/")}, brand_kids),
    class_if(el("div", {"class": "vy-links"}, items), {"_nav": "open"}),
    el("div", {"class": "vy-nav-end"}, end)])])
}

# items: [["Home", "/", "home"], ["Search", "/s", "search"]]
public sig bottombar(items, active: String = "") {
  var kids = []
  for it in items {
    var inner = []
    if len(it) > 2 { inner.add(icon(it[2])) }
    inner.add(el("span", {}, it[0]))
    kids.add(el("a", {"href": it[1], "class": active == it[1] ? "active" : ""}, inner))
  }
  return el("nav", {"class": "vy-bottombar"}, kids)
}

public sig fab(name: String, action = null, label: String = "") {
  var a = {"class": "vy-btn primary fab vy-fab", "type": "button", "aria-label": label == "" ? name : label}
  if action != null { a["data-on-click"] = json.stringify(action) }
  return el("button", a, [icon(name, 24)])
}

# ------------------------------------------------------------------ page
public sig css() -> String {
  return ":root{--vy-accent:#6366f1;--vy-accent-text:#fff;--vy-bg:#f8fafc;--vy-surface:#fff;--vy-surface-2:#f1f5f9;--vy-text:#0f172a;--vy-muted:#64748b;--vy-border:#e2e8f0;--vy-danger:#dc2626;--vy-ok:#059669;--vy-warn:#d97706;--vy-info:#0284c7;--vy-radius:12px;--vy-radius-sm:8px;--vy-radius-lg:20px;--vy-gap:.85rem;--vy-font:Inter,ui-sans-serif,system-ui,-apple-system,\"Segoe UI\",Roboto,\"Helvetica Neue\",Arial,sans-serif;--vy-mono:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;--vy-shadow-sm:0 1px 2px rgba(15,23,42,.06);--vy-shadow:0 1px 3px rgba(15,23,42,.08),0 8px 24px -8px rgba(15,23,42,.12);--vy-shadow-lg:0 4px 6px rgba(15,23,42,.05),0 24px 48px -12px rgba(15,23,42,.22);--vy-ring:color-mix(in srgb,var(--vy-accent) 35%,transparent);--vy-grad:linear-gradient(135deg,var(--vy-accent),color-mix(in srgb,var(--vy-accent) 50%,#ec4899));--vy-ease:cubic-bezier(.2,.8,.2,1);--vy-appbar-h:60px}\n" +
    "@media (prefers-color-scheme:dark){:root:not([data-theme=light]){--vy-accent:#818cf8;--vy-accent-text:#0b0f1a;--vy-bg:#0b0f1a;--vy-surface:#131a2a;--vy-surface-2:#1a2236;--vy-text:#e8ecf5;--vy-muted:#94a3b8;--vy-border:#26314a;--vy-danger:#f87171;--vy-ok:#34d399;--vy-warn:#fbbf24;--vy-info:#38bdf8;--vy-shadow-sm:0 1px 2px rgba(0,0,0,.4);--vy-shadow:0 1px 3px rgba(0,0,0,.4),0 8px 24px -8px rgba(0,0,0,.6);--vy-shadow-lg:0 24px 48px -12px rgba(0,0,0,.7)}}\n" +
    ":root[data-theme=dark]{--vy-accent:#818cf8;--vy-accent-text:#0b0f1a;--vy-bg:#0b0f1a;--vy-surface:#131a2a;--vy-surface-2:#1a2236;--vy-text:#e8ecf5;--vy-muted:#94a3b8;--vy-border:#26314a;--vy-danger:#f87171;--vy-ok:#34d399;--vy-warn:#fbbf24;--vy-info:#38bdf8;--vy-shadow-sm:0 1px 2px rgba(0,0,0,.4);--vy-shadow:0 1px 3px rgba(0,0,0,.4),0 8px 24px -8px rgba(0,0,0,.6);--vy-shadow-lg:0 24px 48px -12px rgba(0,0,0,.7)}\n" +
    "*,*::before,*::after{box-sizing:border-box}html{-webkit-text-size-adjust:100%;scroll-behavior:smooth}\n" +
    "body{margin:0;background:var(--vy-bg);color:var(--vy-text);font:16px/1.6 var(--vy-font);-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility;min-height:100vh}\n" +
    "h1,h2,h3,h4{line-height:1.15;margin:0;letter-spacing:-.02em;font-weight:700}h1{font-size:clamp(1.9rem,4vw,2.5rem)}h2{font-size:clamp(1.45rem,3vw,1.8rem)}h3{font-size:1.2rem}h4{font-size:1rem}p{margin:0}\n" +
    "a{color:var(--vy-accent);text-decoration-thickness:1px;text-underline-offset:3px}a:hover{text-decoration-thickness:2px}\n" +
    "img,svg{max-width:100%}::selection{background:var(--vy-ring)}\n" +
    "code,kbd,pre{font-family:var(--vy-mono);font-size:.88em}code{background:var(--vy-surface-2);border:1px solid var(--vy-border);padding:.1em .4em;border-radius:6px}\n" +
    "pre.vy-pre{background:var(--vy-surface-2);border:1px solid var(--vy-border);border-radius:var(--vy-radius);padding:1rem 1.1rem;overflow:auto;margin:0;line-height:1.55}pre.vy-pre code{background:none;border:0;padding:0}\n" +
    "kbd{background:var(--vy-surface);border:1px solid var(--vy-border);border-bottom-width:2px;border-radius:6px;padding:.1em .45em}\n" +
    ":focus-visible{outline:2px solid var(--vy-accent);outline-offset:2px}\n" +
    "/* typography */\n" +
    ".vy-display{font-size:clamp(2.4rem,6vw,4rem);font-weight:800;letter-spacing:-.035em;line-height:1.05}.vy-lead{font-size:1.2rem;color:var(--vy-muted);line-height:1.6}.vy-overline{font-size:.75rem;font-weight:700;letter-spacing:.12em;text-transform:uppercase;color:var(--vy-accent)}.vy-caption{font-size:.82rem;color:var(--vy-muted)}.vy-muted{color:var(--vy-muted)}.vy-center{text-align:center}.vy-gradient-text{background:var(--vy-grad);-webkit-background-clip:text;background-clip:text;color:transparent;-webkit-text-fill-color:transparent}.vy-strike{text-decoration:line-through;opacity:.6}.vy-hidden{display:none!important}\n" +
    "/* layout */\n" +
    ".vy-container{width:100%;max-width:1040px;margin:0 auto;padding:1.5rem 1.25rem}.vy-container.wide{max-width:1240px}.vy-container.narrow{max-width:720px}\n" +
    ".vy-section{padding:clamp(2rem,6vw,4.5rem) 0}.vy-root{min-height:100vh;display:flex;flex-direction:column}.vy-root>.vy-main{flex:1}\n" +
    ".vy-stack{display:flex;flex-direction:column;gap:var(--vy-gap)}.vy-row{display:flex;flex-wrap:wrap;align-items:center;gap:var(--vy-gap)}.vy-row.nowrap{flex-wrap:nowrap}\n" +
    ".vy-box{position:relative}.vy-grow{flex:1 1 0;min-width:0}.vy-between{justify-content:space-between}.vy-wrap{flex-wrap:wrap}\n" +
    ".vy-grid{display:grid;gap:var(--vy-gap);grid-template-columns:repeat(var(--cols,2),minmax(0,1fr))}.vy-grid.auto{grid-template-columns:repeat(auto-fit,minmax(var(--min,240px),1fr))}\n" +
    "@media (max-width:720px){.vy-grid:not(.auto){grid-template-columns:repeat(min(var(--cols,2),var(--cols-sm,1)),minmax(0,1fr))}}\n" +
    "/* app bar */\n" +
    ".vy-nav{position:sticky;top:0;z-index:40;background:color-mix(in srgb,var(--vy-surface) 82%,transparent);backdrop-filter:saturate(180%) blur(14px);-webkit-backdrop-filter:saturate(180%) blur(14px);border-bottom:1px solid var(--vy-border)}\n" +
    ".vy-nav-in{max-width:1240px;margin:0 auto;padding:0 1.25rem;min-height:var(--vy-appbar-h);display:flex;align-items:center;gap:1rem}\n" +
    ".vy-brand{display:inline-flex;align-items:center;gap:.55rem;font-weight:800;font-size:1.1rem;letter-spacing:-.02em;color:var(--vy-text);text-decoration:none}.vy-brand .vy-logo{width:28px;height:28px;border-radius:8px;background:var(--vy-grad);display:inline-block}\n" +
    ".vy-links{display:flex;align-items:center;gap:.25rem;margin-left:1rem}.vy-links a{color:var(--vy-muted);text-decoration:none;font-weight:500;padding:.4rem .75rem;border-radius:999px;transition:background .15s,color .15s}.vy-links a:hover,.vy-links a.active{color:var(--vy-text);background:var(--vy-surface-2)}\n" +
    ".vy-nav-end{margin-left:auto;display:flex;align-items:center;gap:.5rem}.vy-burger{display:none}\n" +
    "@media (max-width:760px){.vy-burger{display:inline-flex}.vy-links{display:none;position:absolute;top:var(--vy-appbar-h);left:0;right:0;flex-direction:column;align-items:stretch;margin:0;padding:.75rem 1rem 1rem;background:var(--vy-surface);border-bottom:1px solid var(--vy-border);box-shadow:var(--vy-shadow)}.vy-links.open{display:flex}.vy-links a{padding:.7rem .9rem;border-radius:var(--vy-radius-sm)}}\n" +
    ".vy-bottombar{position:sticky;bottom:0;z-index:30;display:flex;justify-content:space-around;background:color-mix(in srgb,var(--vy-surface) 88%,transparent);backdrop-filter:blur(14px);border-top:1px solid var(--vy-border);padding:.4rem .5rem calc(.4rem + env(safe-area-inset-bottom))}\n" +
    ".vy-bottombar a{display:flex;flex-direction:column;align-items:center;gap:2px;font-size:.72rem;font-weight:600;color:var(--vy-muted);text-decoration:none;padding:.35rem .9rem;border-radius:999px}.vy-bottombar a.active{color:var(--vy-accent);background:color-mix(in srgb,var(--vy-accent) 12%,transparent)}\n" +
    ".vy-fab{position:fixed;right:1.25rem;bottom:1.25rem;z-index:35}\n" +
    "/* buttons */\n" +
    ".vy-btn{--b:var(--vy-surface);font:inherit;font-weight:600;font-size:.95rem;line-height:1;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:.5rem;border:1px solid var(--vy-border);background:var(--b);color:var(--vy-text);padding:.7rem 1.15rem;border-radius:var(--vy-radius-sm);text-decoration:none;box-shadow:var(--vy-shadow-sm);transition:transform .15s var(--vy-ease),box-shadow .15s,background .15s,border-color .15s,filter .15s;user-select:none;-webkit-tap-highlight-color:transparent}\n" +
    ".vy-btn:hover{border-color:color-mix(in srgb,var(--vy-text) 22%,var(--vy-border));box-shadow:var(--vy-shadow);transform:translateY(-1px)}.vy-btn:active{transform:translateY(0) scale(.98);box-shadow:var(--vy-shadow-sm)}\n" +
    ".vy-btn.primary{background:var(--vy-accent);color:var(--vy-accent-text);border-color:transparent;box-shadow:0 1px 2px rgba(0,0,0,.15),0 6px 16px -6px var(--vy-accent),inset 0 1px 0 rgba(255,255,255,.18)}.vy-btn.primary:hover{filter:brightness(1.07);border-color:transparent}\n" +
    ".vy-btn.tonal{background:color-mix(in srgb,var(--vy-accent) 13%,var(--vy-surface));color:var(--vy-accent);border-color:transparent;box-shadow:none}.vy-btn.outline{background:transparent;color:var(--vy-accent);border-color:color-mix(in srgb,var(--vy-accent) 55%,transparent);box-shadow:none}\n" +
    ".vy-btn.ghost,.vy-btn.text{background:transparent;border-color:transparent;box-shadow:none}.vy-btn.ghost:hover,.vy-btn.text:hover{background:var(--vy-surface-2);box-shadow:none}.vy-btn.text{color:var(--vy-accent)}\n" +
    ".vy-btn.danger{background:var(--vy-danger);color:#fff;border-color:transparent}.vy-btn.gradient{background:var(--vy-grad);color:#fff;border-color:transparent;box-shadow:0 8px 20px -8px var(--vy-accent)}\n" +
    ".vy-btn.sm{padding:.45rem .8rem;font-size:.85rem}.vy-btn.lg{padding:.9rem 1.6rem;font-size:1.05rem;border-radius:var(--vy-radius)}.vy-btn.pill{border-radius:999px}.vy-btn.block{display:flex;width:100%}\n" +
    ".vy-btn.icon{padding:.6rem;border-radius:50%;aspect-ratio:1}.vy-btn.fab{width:56px;height:56px;padding:0;border-radius:18px;box-shadow:var(--vy-shadow-lg)}\n" +
    ".vy-btn[disabled]{opacity:.5;cursor:not-allowed;transform:none;box-shadow:none;filter:none}\n" +
    "/* cards */\n" +
    ".vy-card{background:var(--vy-surface);border:1px solid var(--vy-border);border-radius:var(--vy-radius-lg);padding:1.25rem;display:flex;flex-direction:column;gap:var(--vy-gap);box-shadow:var(--vy-shadow-sm);transition:transform .25s var(--vy-ease),box-shadow .25s,border-color .25s}\n" +
    ".vy-card.elevated{border-color:transparent;box-shadow:var(--vy-shadow)}.vy-card.filled{background:var(--vy-surface-2);border-color:transparent;box-shadow:none}.vy-card.outlined{box-shadow:none}.vy-card.glass{background:color-mix(in srgb,var(--vy-surface) 60%,transparent);backdrop-filter:blur(16px)}\n" +
    ".vy-card.interactive,.vy-lift{cursor:pointer}.vy-card.interactive:hover,.vy-lift:hover{transform:translateY(-4px);box-shadow:var(--vy-shadow-lg);border-color:color-mix(in srgb,var(--vy-accent) 30%,var(--vy-border))}\n" +
    ".vy-card.flush{padding:0;overflow:hidden}.vy-card>h3{margin-bottom:-.15rem}\n" +
    "/* forms */\n" +
    ".vy-field{display:flex;flex-direction:column;gap:.35rem}.vy-field>label{font-weight:600;font-size:.88rem}\n" +
    ".vy-input{font:inherit;padding:.65rem .8rem;border:1px solid var(--vy-border);border-radius:var(--vy-radius-sm);background:var(--vy-surface);color:var(--vy-text);width:100%;transition:border-color .15s,box-shadow .15s;box-shadow:var(--vy-shadow-sm);appearance:none;-webkit-appearance:none}\n" +
    ".vy-input::placeholder{color:color-mix(in srgb,var(--vy-muted) 70%,transparent)}.vy-input:hover{border-color:color-mix(in srgb,var(--vy-text) 25%,var(--vy-border))}.vy-input:focus,.vy-input:focus-visible{outline:none;border-color:var(--vy-accent);box-shadow:0 0 0 4px var(--vy-ring)}\n" +
    "select.vy-input{background-image:url(\"data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 24 24' fill='none' stroke='%2394a3b8' stroke-width='2.5' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpath d='M6 9l6 6 6-6'/%3E%3C/svg%3E\");background-repeat:no-repeat;background-position:right .8rem center;padding-right:2.2rem}\n" +
    "textarea.vy-input{resize:vertical;min-height:5rem}.vy-error{color:var(--vy-danger);font-size:.84rem;font-weight:500}.vy-field small{font-size:.8rem}\n" +
    ".vy-check{display:inline-flex;align-items:center;gap:.6rem;cursor:pointer;font-weight:500}.vy-check input{width:1.1rem;height:1.1rem;accent-color:var(--vy-accent);margin:0}\n" +
    ".vy-switch{display:inline-flex;align-items:center;gap:.7rem;cursor:pointer;font-weight:500}.vy-switch input{position:absolute;opacity:0;width:0;height:0}\n" +
    ".vy-switch .vy-track{width:44px;height:26px;border-radius:999px;background:color-mix(in srgb,var(--vy-muted) 40%,var(--vy-surface-2));position:relative;transition:background .2s;flex:none}.vy-switch .vy-track::after{content:\"\";position:absolute;top:3px;left:3px;width:20px;height:20px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.3);transition:transform .22s var(--vy-ease)}\n" +
    ".vy-switch input:checked+.vy-track{background:var(--vy-accent)}.vy-switch input:checked+.vy-track::after{transform:translateX(18px)}.vy-switch input:focus-visible+.vy-track{box-shadow:0 0 0 4px var(--vy-ring)}\n" +
    ".vy-range{width:100%;accent-color:var(--vy-accent);height:1.4rem;cursor:pointer}\n" +
    ".vy-radio{display:flex;flex-direction:column;gap:.5rem}.vy-radio label{display:flex;align-items:center;gap:.6rem;cursor:pointer;font-weight:500}.vy-radio input{accent-color:var(--vy-accent);width:1.05rem;height:1.05rem;margin:0}\n" +
    ".vy-search{position:relative}.vy-search .vy-ico{position:absolute;left:.8rem;top:50%;transform:translateY(-50%);color:var(--vy-muted);pointer-events:none}.vy-search .vy-input{padding-left:2.4rem}\n" +
    "/* data display */\n" +
    ".vy-table{width:100%;border-collapse:separate;border-spacing:0;background:var(--vy-surface);border:1px solid var(--vy-border);border-radius:var(--vy-radius);overflow:hidden;box-shadow:var(--vy-shadow-sm)}\n" +
    ".vy-table th,.vy-table td{padding:.75rem 1rem;text-align:left;border-bottom:1px solid var(--vy-border)}.vy-table tr:last-child td{border-bottom:0}.vy-table th{background:var(--vy-surface-2);color:var(--vy-muted);font-size:.78rem;font-weight:700;text-transform:uppercase;letter-spacing:.06em}.vy-table tbody tr{transition:background .12s}.vy-table tbody tr:hover{background:color-mix(in srgb,var(--vy-accent) 5%,transparent)}\n" +
    ".vy-scroll-x{overflow-x:auto}.vy-badge{display:inline-flex;align-items:center;gap:.3rem;padding:.15rem .65rem;border-radius:999px;font-size:.78rem;font-weight:600;border:1px solid var(--vy-border);background:var(--vy-surface-2)}\n" +
    ".vy-badge.primary{background:color-mix(in srgb,var(--vy-accent) 14%,transparent);color:var(--vy-accent);border-color:transparent}.vy-badge.ok{background:color-mix(in srgb,var(--vy-ok) 14%,transparent);color:var(--vy-ok);border-color:transparent}.vy-badge.danger{background:color-mix(in srgb,var(--vy-danger) 14%,transparent);color:var(--vy-danger);border-color:transparent}.vy-badge.warn{background:color-mix(in srgb,var(--vy-warn) 16%,transparent);color:var(--vy-warn);border-color:transparent}.vy-badge.info{background:color-mix(in srgb,var(--vy-info) 14%,transparent);color:var(--vy-info);border-color:transparent}\n" +
    ".vy-chip{font:inherit;font-size:.88rem;font-weight:500;display:inline-flex;align-items:center;gap:.4rem;padding:.35rem .85rem;border-radius:999px;border:1px solid var(--vy-border);background:var(--vy-surface);color:var(--vy-text);cursor:pointer;transition:all .15s}.vy-chip:hover{border-color:var(--vy-accent)}.vy-chip.selected{background:color-mix(in srgb,var(--vy-accent) 14%,var(--vy-surface));border-color:var(--vy-accent);color:var(--vy-accent)}\n" +
    ".vy-alert{display:flex;gap:.7rem;align-items:flex-start;padding:.85rem 1rem;border-radius:var(--vy-radius);border:1px solid var(--vy-border);border-left:4px solid var(--vy-muted);background:var(--vy-surface)}\n" +
    ".vy-alert.ok{border-left-color:var(--vy-ok);background:color-mix(in srgb,var(--vy-ok) 8%,var(--vy-surface))}.vy-alert.danger{border-left-color:var(--vy-danger);background:color-mix(in srgb,var(--vy-danger) 8%,var(--vy-surface))}.vy-alert.warn{border-left-color:var(--vy-warn);background:color-mix(in srgb,var(--vy-warn) 9%,var(--vy-surface))}.vy-alert.info{border-left-color:var(--vy-info);background:color-mix(in srgb,var(--vy-info) 8%,var(--vy-surface))}\n" +
    ".vy-list{margin:0;padding-left:1.25rem;display:flex;flex-direction:column;gap:.3rem}\n" +
    ".vy-li{display:flex;align-items:center;gap:.85rem;padding:.75rem 1rem;border-bottom:1px solid var(--vy-border)}.vy-li:last-child{border-bottom:0}.vy-li .vy-li-main{flex:1;min-width:0;display:flex;flex-direction:column}.vy-li .vy-li-sub{color:var(--vy-muted);font-size:.86rem}\n" +
    ".vy-lis{background:var(--vy-surface);border:1px solid var(--vy-border);border-radius:var(--vy-radius);overflow:hidden}\n" +
    ".vy-avatar{--s:40px;width:var(--s);height:var(--s);border-radius:50%;background:var(--vy-grad);color:#fff;display:inline-flex;align-items:center;justify-content:center;font-weight:700;font-size:calc(var(--s)*.4);overflow:hidden;flex:none;box-shadow:0 0 0 2px var(--vy-surface)}.vy-avatar img{width:100%;height:100%;object-fit:cover}\n" +
    ".vy-avatars{display:flex}.vy-avatars .vy-avatar+.vy-avatar{margin-left:-.6rem}\n" +
    ".vy-stat{display:flex;flex-direction:column;gap:.2rem}.vy-stat .vy-stat-v{font-size:2rem;font-weight:800;letter-spacing:-.03em;line-height:1.1}.vy-stat .vy-stat-l{color:var(--vy-muted);font-size:.85rem;font-weight:500}.vy-stat .vy-delta{font-size:.82rem;font-weight:600}.vy-delta.up{color:var(--vy-ok)}.vy-delta.down{color:var(--vy-danger)}\n" +
    ".vy-crumbs{display:flex;flex-wrap:wrap;align-items:center;gap:.4rem;font-size:.88rem;color:var(--vy-muted)}.vy-crumbs a{color:var(--vy-muted);text-decoration:none}.vy-crumbs a:hover{color:var(--vy-accent)}.vy-crumbs span.cur{color:var(--vy-text);font-weight:600}\n" +
    ".vy-hr,hr{border:0;border-top:1px solid var(--vy-border);width:100%;margin:0}\n" +
    ".vy-ico{width:1.25em;height:1.25em;flex:none;vertical-align:-.2em;stroke:currentColor;fill:none;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}\n" +
    ".vy-iconbox{display:inline-flex;align-items:center;justify-content:center;width:44px;height:44px;border-radius:12px;background:color-mix(in srgb,var(--vy-accent) 13%,transparent);color:var(--vy-accent);flex:none}.vy-iconbox .vy-ico{width:22px;height:22px}\n" +
    "/* progress, loading */\n" +
    ".vy-progress{height:8px;border-radius:999px;background:var(--vy-surface-2);overflow:hidden;border:1px solid var(--vy-border)}.vy-progress>span{display:block;height:100%;width:0;background:var(--vy-grad);border-radius:inherit;transition:width .5s var(--vy-ease)}\n" +
    ".vy-spinner{width:1.6rem;height:1.6rem;border-radius:50%;border:3px solid color-mix(in srgb,var(--vy-accent) 20%,transparent);border-top-color:var(--vy-accent);animation:vy-spin .8s linear infinite;display:inline-block}@keyframes vy-spin{to{transform:rotate(360deg)}}\n" +
    ".vy-skeleton{background:linear-gradient(90deg,var(--vy-surface-2) 25%,color-mix(in srgb,var(--vy-surface-2) 55%,var(--vy-surface)) 50%,var(--vy-surface-2) 75%);background-size:200% 100%;animation:vy-shimmer 1.4s infinite;border-radius:8px;min-height:1rem}@keyframes vy-shimmer{to{background-position:-200% 0}}\n" +
    "/* tabs, accordion */\n" +
    ".vy-tabs{display:flex;gap:.25rem;border-bottom:1px solid var(--vy-border);overflow-x:auto}.vy-tab{font:inherit;font-weight:600;background:none;border:0;color:var(--vy-muted);padding:.7rem 1rem;cursor:pointer;border-bottom:2px solid transparent;margin-bottom:-1px;white-space:nowrap;transition:color .15s,border-color .15s}.vy-tab:hover{color:var(--vy-text)}.vy-tab.active{color:var(--vy-accent);border-bottom-color:var(--vy-accent)}\n" +
    ".vy-tabs.pills{border:0;background:var(--vy-surface-2);padding:.3rem;border-radius:999px;width:fit-content;max-width:100%}.vy-tabs.pills .vy-tab{border:0;border-radius:999px;margin:0;padding:.45rem 1.1rem}.vy-tabs.pills .vy-tab.active{background:var(--vy-surface);color:var(--vy-text);box-shadow:var(--vy-shadow-sm)}\n" +
    ".vy-acc{border:1px solid var(--vy-border);border-radius:var(--vy-radius);background:var(--vy-surface);overflow:hidden}.vy-acc+.vy-acc{margin-top:.5rem}.vy-acc summary{list-style:none;cursor:pointer;padding:.95rem 1.1rem;font-weight:600;display:flex;align-items:center;justify-content:space-between;gap:1rem}.vy-acc summary::-webkit-details-marker{display:none}.vy-acc summary::after{content:\"\";width:.5rem;height:.5rem;border-right:2px solid var(--vy-muted);border-bottom:2px solid var(--vy-muted);transform:rotate(45deg);transition:transform .2s;flex:none;margin-right:.2rem}.vy-acc[open] summary::after{transform:rotate(-135deg)}.vy-acc .vy-acc-body{padding:0 1.1rem 1.1rem;color:var(--vy-muted)}\n" +
    "/* overlays */\n" +
    ".vy-overlay{position:fixed;inset:0;z-index:100;display:flex;align-items:center;justify-content:center;padding:1rem;background:rgba(8,11,20,.55);backdrop-filter:blur(4px);animation:vy-fade .18s ease-out}.vy-overlay.vy-hidden{display:none!important}\n" +
    ".vy-dialog{width:100%;max-width:480px;max-height:90vh;overflow:auto;background:var(--vy-surface);border:1px solid var(--vy-border);border-radius:var(--vy-radius-lg);box-shadow:var(--vy-shadow-lg);padding:1.5rem;display:flex;flex-direction:column;gap:1rem;animation:vy-pop .25s var(--vy-ease)}.vy-dialog .vy-actions{display:flex;justify-content:flex-end;gap:.5rem;flex-wrap:wrap}\n" +
    "@keyframes vy-fade{from{opacity:0}}@keyframes vy-pop{from{opacity:0;transform:translateY(12px) scale(.96)}}\n" +
    ".vy-toasts{position:fixed;right:1rem;bottom:1rem;z-index:200;display:flex;flex-direction:column;gap:.5rem;align-items:flex-end;pointer-events:none}.vy-toast{pointer-events:auto;background:var(--vy-text);color:var(--vy-bg);padding:.75rem 1.1rem;border-radius:var(--vy-radius);box-shadow:var(--vy-shadow-lg);font-weight:500;max-width:min(92vw,360px);animation:vy-pop .3s var(--vy-ease)}.vy-toast.ok{background:var(--vy-ok);color:#fff}.vy-toast.danger{background:var(--vy-danger);color:#fff}.vy-toast.out{opacity:0;transform:translateY(8px);transition:all .25s}\n" +
    "[data-tip]{position:relative}[data-tip]::after{content:attr(data-tip);position:absolute;left:50%;bottom:calc(100% + 8px);transform:translateX(-50%) translateY(4px);background:var(--vy-text);color:var(--vy-bg);font-size:.78rem;font-weight:500;padding:.3rem .6rem;border-radius:6px;white-space:nowrap;opacity:0;pointer-events:none;transition:all .15s;z-index:60}[data-tip]:hover::after,[data-tip]:focus-visible::after{opacity:1;transform:translateX(-50%)}\n" +
    "/* hero, footer, sections */\n" +
    ".vy-hero{position:relative;overflow:hidden;text-align:center;padding:clamp(3rem,9vw,7rem) 1.25rem;isolation:isolate}.vy-hero::before{content:\"\";position:absolute;inset:-20% -10% auto;height:120%;z-index:-1;background:radial-gradient(600px 300px at 20% 10%,color-mix(in srgb,var(--vy-accent) 28%,transparent),transparent 70%),radial-gradient(500px 280px at 85% 0%,color-mix(in srgb,#ec4899 20%,transparent),transparent 70%),radial-gradient(600px 300px at 50% 100%,color-mix(in srgb,#06b6d4 14%,transparent),transparent 70%)}\n" +
    ".vy-hero .vy-hero-in{max-width:780px;margin:0 auto;display:flex;flex-direction:column;align-items:center;gap:1.25rem}.vy-hero .vy-row{justify-content:center}.vy-hero.left{text-align:left}.vy-hero.left .vy-hero-in{align-items:flex-start;margin:0;max-width:640px}\n" +
    ".vy-footer{border-top:1px solid var(--vy-border);background:var(--vy-surface);padding:2rem 1.25rem;color:var(--vy-muted);font-size:.9rem}.vy-footer-in{max-width:1240px;margin:0 auto;display:flex;flex-wrap:wrap;gap:1rem 2rem;align-items:center;justify-content:space-between}.vy-footer a{color:var(--vy-muted);text-decoration:none}.vy-footer a:hover{color:var(--vy-accent)}\n" +
    ".vy-callout{border-radius:var(--vy-radius-lg);padding:clamp(1.5rem,4vw,2.5rem);background:var(--vy-grad);color:#fff;display:flex;flex-direction:column;gap:1rem;align-items:flex-start}.vy-callout .vy-lead{color:rgba(255,255,255,.85)}.vy-callout .vy-btn{background:#fff;color:#111;border-color:transparent}\n" +
    ".vy-reveal{opacity:0;transform:translateY(18px);transition:opacity .6s var(--vy-ease),transform .6s var(--vy-ease)}.vy-reveal.in{opacity:1;transform:none}\n" +
    ".vy-anim-fade{animation:vy-fade .5s ease-out both}.vy-anim-pop{animation:vy-pop .5s var(--vy-ease) both}\n" +
    "@media (prefers-reduced-motion:reduce){*,*::before,*::after{animation-duration:.01ms!important;transition-duration:.01ms!important;scroll-behavior:auto!important}.vy-reveal{opacity:1;transform:none}}\n" +
    "@media print{.vy-nav,.vy-bottombar,.vy-fab,.vy-toasts{display:none!important}}\n"
}

public sig runtime_js() -> String {
  return "(function(){\n" +
    "var el=document.getElementById(\"vy-state\"),S=el?JSON.parse(el.textContent):{};\n" +
    "var root=document.body,deps=[];\n" +
    "function get(o,p){var v=o;for(var k of String(p).split(\".\")){if(v==null)return undefined;v=v[k]}return v}\n" +
    "function put(o,p,val){var ks=String(p).split(\".\"),v=o;for(var i=0;i<ks.length-1;i++){if(v[ks[i]]==null)v[ks[i]]={};v=v[ks[i]]}v[ks[ks.length-1]]=val}\n" +
    "function lit(t){t=t.trim();try{return JSON.parse(t)}catch(e){return t.replace(/^['\"]|['\"]$/g,\"\")}}\n" +
    "function test(expr,scope){var m=/^(!?)([\\w.@]+)(?:\\s*(==|!=|>=|<=|>|<)\\s*(.+))?$/.exec(expr.trim());if(!m)return false;var v=look(m[2],scope);\n" +
    "if(m[3]){var r=lit(m[4]);switch(m[3]){case\"==\":return v==r;case\"!=\":return v!=r;case\">\":return v>r;case\"<\":return v<r;case\">=\":return v>=r;case\"<=\":return v<=r}}\n" +
    "var t=Array.isArray(v)?v.length>0:!!v;return m[1]?!t:t}\n" +
    "function look(k,scope){if(scope&&k.split(\".\")[0]===\"item\")return get(scope,k);if(k===\"@index\"&&scope)return scope[\"@index\"];return get(S,k)}\n" +
    "function fmt(v){return v==null?\"\":typeof v===\"object\"?JSON.stringify(v):String(v)}\n" +
    "function tpl(t,scope){return t.replace(/\\{([\\w.@]+)\\}/g,function(_,k){return fmt(look(k,scope))})}\n" +
    "function paint(node,scope){\n" +
    " node.querySelectorAll(\"[data-bind]\").forEach(function(n){if(inEach(n,node))return;var v=fmt(look(n.dataset.bind,scope));if(n.textContent!==v)n.textContent=v});\n" +
    " node.querySelectorAll(\"[data-tpl]\").forEach(function(n){if(inEach(n,node))return;var v=tpl(n.dataset.tpl,scope);if(n.textContent!==v)n.textContent=v});\n" +
    " node.querySelectorAll(\"[data-show]\").forEach(function(n){if(inEach(n,node))return;n.classList.toggle(\"vy-hidden\",!test(n.dataset.show,scope))});\n" +
    " node.querySelectorAll(\"[data-class]\").forEach(function(n){if(inEach(n,node))return;var c=JSON.parse(n.dataset.class);for(var k in c)n.classList.toggle(c[k],test(k,scope))});\n" +
    " node.querySelectorAll(\"[data-disabled]\").forEach(function(n){if(inEach(n,node))return;n.disabled=test(n.dataset.disabled,scope)});\n" +
    " node.querySelectorAll(\"[data-model]\").forEach(function(n){if(inEach(n,node))return;var v=get(S,n.dataset.model);\n" +
    "  if(n.type===\"checkbox\")n.checked=!!v;else if(n.type===\"radio\")n.checked=fmt(v)===n.value;else if(document.activeElement!==n&&n.value!==fmt(v))n.value=fmt(v)});\n" +
    " node.querySelectorAll(\"[data-width]\").forEach(function(n){if(inEach(n,node))return;var w=Number(look(n.dataset.width,scope))||0;n.style.width=Math.max(0,Math.min(100,w))+\"%\"});\n" +
    " node.querySelectorAll(\"[data-each]\").forEach(function(n){if(inEach(n,node))return;each(n)})}\n" +
    "function inEach(n,top){var p=n.parentElement;while(p&&p!==top){if(p.hasAttribute(\"data-each\")||p.tagName===\"TEMPLATE\")return true;p=p.parentElement}return false}\n" +
    "function each(host){var list=get(S,host.dataset.each)||[],tpl=host.querySelector(\":scope > template\");\n" +
    " var sig=JSON.stringify(list);if(host._sig===sig)return;host._sig=sig;\n" +
    " Array.from(host.children).forEach(function(c){if(c!==tpl)c.remove()});\n" +
    " if(!list.length&&host.dataset.empty){var e=document.createElement(\"div\");e.className=\"vy-muted\";e.textContent=host.dataset.empty;host.appendChild(e)}\n" +
    " list.forEach(function(item,i){var f=tpl.content.cloneNode(true),w=document.createElement(\"div\");w.className=\"vy-item\";w.dataset.index=i;w.appendChild(f);\n" +
    "  var scope={item:item,\"@index\":i};w._scope=scope;host.appendChild(w);paintItem(w,scope)})}\n" +
    "function paintItem(w,scope){\n" +
    " w.querySelectorAll(\"[data-bind]\").forEach(function(n){n.textContent=fmt(look(n.dataset.bind,scope))});\n" +
    " w.querySelectorAll(\"[data-tpl]\").forEach(function(n){n.textContent=tpl(n.dataset.tpl,scope)});\n" +
    " w.querySelectorAll(\"[data-show]\").forEach(function(n){n.classList.toggle(\"vy-hidden\",!test(n.dataset.show,scope))});\n" +
    " w.querySelectorAll(\"[data-class]\").forEach(function(n){var c=JSON.parse(n.dataset.class);for(var k in c)n.classList.toggle(c[k],test(k,scope))})}\n" +
    "function theme(m){var r=document.documentElement,cur=r.dataset.theme||(matchMedia(\"(prefers-color-scheme:dark)\").matches?\"dark\":\"light\");var n=m===\"toggle\"?(cur===\"dark\"?\"light\":\"dark\"):m;if(n===\"auto\")r.removeAttribute(\"data-theme\");else r.dataset.theme=n;try{n===\"auto\"?localStorage.removeItem(\"vy-theme\"):localStorage.setItem(\"vy-theme\",n)}catch(e){}}\n" +
    "function toast(msg,kind,ms){var h=document.getElementById(\"vy-toasts\");if(!h){h=document.createElement(\"div\");h.id=\"vy-toasts\";h.className=\"vy-toasts\";h.setAttribute(\"aria-live\",\"polite\");document.body.appendChild(h)}\n" +
    " var t=document.createElement(\"div\");t.className=\"vy-toast \"+(kind||\"\");t.textContent=msg;h.appendChild(t);setTimeout(function(){t.classList.add(\"out\");setTimeout(function(){t.remove()},300)},ms||3200)}\n" +
    "function render(){paint(root,null)}\n" +
    "function run(a,ctx){\n" +
    " if(Array.isArray(a)){return a.reduce(function(p,x){return p.then(function(){return run(x,ctx)})},Promise.resolve())}\n" +
    " var v;switch(a.op){\n" +
    " case\"set\":put(S,a.key,a.value);break;\n" +
    " case\"inc\":put(S,a.key,(Number(get(S,a.key))||0)+(a.by==null?1:a.by));break;\n" +
    " case\"toggle\":put(S,a.key,!get(S,a.key));break;\n" +
    " case\"copy\":put(S,a.key,get(S,a.from));break;\n" +
    " case\"push\":v=a.from?get(S,a.from):a.value;if(a.skip_empty&&(v==null||String(v).trim()===\"\")){if(a.clear&&a.from)put(S,a.from,\"\");break}\n" +
    "  var arr=get(S,a.key)||[];put(S,a.key,arr.concat([a.as?(function(){var o={};o[a.as]=v;if(a.extra)for(var k in a.extra)o[k]=a.extra[k];return o})():v]));if(a.clear)put(S,a.from,a.clear_to==null?\"\":a.clear_to);break;\n" +
    " case\"remove\":if(ctx&&ctx.index!=null){var l=(get(S,a.key)||[]).slice();l.splice(ctx.index,1);put(S,a.key,l)}break;\n" +
    " case\"toggle_item\":if(ctx&&ctx.index!=null){var l2=(get(S,a.key)||[]).map(function(x,i){if(i===ctx.index){var c=Object.assign({},x);c[a.field]=!c[a.field];return c}return x});put(S,a.key,l2)}break;\n" +
    " case\"post\":case\"get\":{var send={};(a.send||[]).forEach(function(k){send[k]=get(S,k)});put(S,\"_busy\",true);put(S,\"_error\",\"\");render();\n" +
    "  var opt={method:a.op===\"post\"?\"POST\":\"GET\",headers:{\"Content-Type\":\"application/json\",\"Accept\":\"application/json\"}};if(a.op===\"post\")opt.body=JSON.stringify(send);\n" +
    "  return fetch(a.url,opt).then(function(r){return r.json().catch(function(){return{}}).then(function(d){if(!r.ok){put(S,\"_error\",d.error||(\"HTTP \"+r.status));if(d.errors)put(S,\"_errors\",d.errors);return}\n" +
    "   put(S,\"_errors\",{});if(a.into)put(S,a.into,d);else for(var k in d)S[k]=d[k];if(a.then)return run(a.then,ctx)})}).catch(function(e){put(S,\"_error\",String(e))}).then(function(){put(S,\"_busy\",false);render()})}\n" +
    " case\"theme\":theme(a.value||\"toggle\");break;\n" +
    " case\"toast\":toast(a.message,a.kind,a.ms);break;\n" +
    " case\"clipboard\":try{navigator.clipboard.writeText(String(a.from?get(S,a.from):a.value))}catch(e){}break;\n" +
    " case\"scroll\":var t=document.querySelector(a.to);if(t)t.scrollIntoView({behavior:\"smooth\"});break;\n" +
    " case\"navigate\":location.href=a.url;break}\n" +
    " return Promise.resolve()}\n" +
    "function handler(sel,attr,evt,pick){root.addEventListener(evt,function(e){var n=e.target.closest(sel);if(!n)return;if(pick)pick(n,e)})}\n" +
    "root.addEventListener(\"click\",function(e){var n=e.target.closest(\"[data-on-click]\");if(!n)return;if(n.tagName===\"A\"&&!n.dataset.onClick)return;e.preventDefault();\n" +
    " var it=n.closest(\".vy-item\"),ctx=it?{index:Number(it.dataset.index)}:null;run(JSON.parse(n.dataset.onClick),ctx).then(render)});\n" +
    "root.addEventListener(\"input\",function(e){var n=e.target.closest(\"[data-model]\");if(!n)return;put(S,n.dataset.model,n.type===\"checkbox\"?n.checked:((n.type===\"number\"||n.type===\"range\")&&n.value!==\"\"?Number(n.value):n.value));render()});\n" +
    "root.addEventListener(\"change\",function(e){var n=e.target.closest(\"[data-model]\");if(!n||n.tagName!==\"SELECT\"&&n.type!==\"checkbox\"&&n.type!==\"radio\")return;put(S,n.dataset.model,n.type===\"checkbox\"?n.checked:n.value);render()});\n" +
    "root.addEventListener(\"click\",function(e){var d=e.target.closest(\"[data-dismiss]\");if(d&&e.target===d){put(S,d.dataset.dismiss,false);render()}});\n" +
    "document.addEventListener(\"keydown\",function(e){if(e.key!==\"Escape\")return;var o=document.querySelector(\".vy-overlay[data-dismiss]:not(.vy-hidden)\");if(o){put(S,o.dataset.dismiss,false);render()}});\n" +
    "if(\"IntersectionObserver\"in window){var io=new IntersectionObserver(function(es){es.forEach(function(x){if(x.isIntersecting){x.target.classList.add(\"in\");io.unobserve(x.target)}})},{threshold:.12});document.querySelectorAll(\".vy-reveal\").forEach(function(n){io.observe(n)})}else document.querySelectorAll(\".vy-reveal\").forEach(function(n){n.classList.add(\"in\")});\n" +
    "root.addEventListener(\"submit\",function(e){var f=e.target.closest(\"form[data-on-submit]\");if(!f)return;e.preventDefault();run(JSON.parse(f.dataset.onSubmit),null).then(render)});\n" +
    "window.vy={state:S,render:render,run:run,theme:theme,toast:toast};\n" +
    "render();\n" +
    "})();\n"
}

# Theme overrides, e.g. {"accent": "#0ea5e9", "radius": "4px", "font": "Georgia, serif", "dark": {"accent": "#38bdf8"}}.
# Use vyra.theme("emerald") to derive one from a single color.
sig theme_vars(values) -> String {
  var out = ""
  for key in values.keys() {
    if key != "dark" { out = out + "--vy-" + str(key) + ":" + str(values[key]) + ";" }
  }
  return out
}

sig theme_css(theme) -> String {
  if theme == null || len(theme) == 0 { return "" }
  var out = ":root{" + theme_vars(theme) + "}"
  if theme.has("dark") {
    let d = theme_vars(theme["dark"])
    out = out + "@media (prefers-color-scheme:dark){:root:not([data-theme=light]){" + d + "}}:root[data-theme=dark]{" + d + "}"
  }
  return out
}

# Full HTML document. options: state (Dict), theme (Dict), head (raw html), extra_css, extra_js, lang, scheme ("light"/"dark").
public sig page(title: String, body, options = {}) -> String {
  var state = options.get("state", {})
  state = state == null ? {} : state
  let state_json = json.stringify(state).replace("<", "\\u003c")
  var scheme = ""
  if options.has("scheme") { scheme = " data-theme=\"" + str(options["scheme"]) + "\"" }
  var out = "<!doctype html><html lang=\"" + str(options.get("lang", "en")) + "\"" + scheme + "><head><meta charset=\"utf-8\">"
  out = out + "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>" + esc(title) + "</title>"
  if options.has("description") { out = out + "<meta name=\"description\" content=\"" + esc(options["description"]) + "\">" }
  out = out + "<meta name=\"theme-color\" content=\"" + esc(options.get("theme_color", "#6366f1")) + "\">"
  let emoji = str(options.get("icon", ""))
  if emoji != "" { out = out + "<link rel=\"icon\" href=\"data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 100 100%22><text y=%22.9em%22 font-size=%2290%22>" + emoji + "</text></svg>\">" }
  out = out + "<script>try{var t=localStorage.getItem(\"vy-theme\");if(t)document.documentElement.setAttribute(\"data-theme\",t)}catch(e){}</script>"
  out = out + "<style>" + css() + theme_css(options.get("theme", {})) + str(options.get("extra_css", "")) + "</style>"
  out = out + str(options.get("head", "")) + "</head><body>" + render(body)
  out = out + "<script type=\"application/json\" id=\"vy-state\">" + state_json + "</script>"
  out = out + "<script>" + runtime_js() + "</script>" + str(options.get("extra_js", "")) + "</body></html>"
  return out
}

# Register a GET route that renders a page. `build(req)` returns a page String, a web response
# Dict, or a node / list of nodes (wrapped with the title and options given here).
public sig mount(app, pattern: String, build, title: String = "App", options = {}) {
  app.on_get(pattern, (req) => {
    let result = build(req)
    if is_string(result) { return web.html(result) }
    if type_name(result) == "dict" && result.has("status") { return result }
    return web.html(page(title, result, options))
  })
}

# ------------------------------------------------------------------ Compose-style API
# Live-text helpers used by vycompose (the declarative Compose-style builder lives in the vycompose module).
# `{key}` in a text stays in sync with the page state in the browser.

sig fmt_value(v) -> String {
  if v == null { return "" }
  if is_string(v) { return v }
  let t = type_name(v)
  if t == "dict" || t.starts_with("array") { return json.stringify(v) }
  return str(v)
}

sig state_get(state, path: String) {
  var v = state
  for key in path.split(".") {
    if v != null && is_list(v) && key == "length" { return len(v) }
    if v == null || type_name(v) != "dict" || !v.has(key) { return null }
    v = v[key]
  }
  return v
}

let TOKEN_CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.@"

sig valid_token(t: String) -> Bool {
  if len(t) == 0 { return false }
  for ch in t {
    if !TOKEN_CHARS.contains(str(ch)) { return false }
  }
  return true
}

# The {names} inside `text`, in order.
sig template_tokens(text: String) {
  var out = []
  let parts = text.split("{")
  var i = 1
  while i < len(parts) {
    let part = parts[i]
    if part.contains("}") {
      let t = part.split("}")[0]
      if valid_token(t) { out.add(t) }
    }
    i = i + 1
  }
  return out
}

sig token_root(token: String) -> String { return token.split(".")[0] }

sig is_item_token(token: String) -> Bool {
  let root = token_root(token)
  return root == "item" || root == "@index"
}

# First-paint text: {key} placeholders replaced with the declared initial state.
sig fill_template(text: String, state) -> String {
  var out = text
  for t in template_tokens(text) {
    if !is_item_token(t) && state.has(token_root(t)) {
      out = out.replace("{" + t + "}", fmt_value(state_get(state, t)))
    }
  }
  return out
}

sig finish(node, mod, toggles) {
  var out = node
  if mod != null && len(mod) > 0 { out = style(out, mod) }
  if toggles != null && len(toggles) > 0 { out = class_if(out, toggles) }
  return out
}

# Text with {state} placeholders that stay live in the browser (a plain String when it has none).
public sig live_text(value, state) {
  if is_string(value) {
    for t in template_tokens(value) {
      if is_item_token(t) || state.has(token_root(t)) {
        return el("span", {"data-tpl": value}, fill_template(value, state))
      }
    }
  }
  return value
}

# Two-way bound multi-line input.
public sig textarea_bound(key: String, label: String = "", rows: Int = 4, placeholder: String = "") {
  var a = {"class": "vy-input", "id": "f-" + key, "name": key, "rows": str(rows), "data-model": key}
  if placeholder != "" { a["placeholder"] = placeholder }
  return field_wrap(key, label, el("textarea", a, []))
}

# Shared by every Scope of one page render.
public class PageContext {
  public var state = {}
  public var request = null
  public var title = ""
}

