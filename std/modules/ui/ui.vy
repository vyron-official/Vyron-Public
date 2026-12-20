# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package ui

# ui - build reactive, styled web UIs in Vyron instead of hand-writing HTML/CSS/JS.
#
#   import ui
#   import web
#
#   var app = web.app()
#   sig home(req) {
#     let view = ui.container([
#       ui.h1("Counter"),
#       ui.card("Clicks", [
#         ui.row([ui.span(ui.bind("count")), ui.button("+1", ui.inc("count"), "primary")])
#       ])
#     ])
#     return ui.page("Demo", [ui.navbar("Demo", [["Home", "/"]]), view], {"state": {"count": 0}})
#   }
#   ui.mount(app, "/", home)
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
# links: [[label, href], ...]
public sig navbar(brand: String, links) {
  var items = [el("a", {"class": "vy-brand", "href": "/", "style": {"text-decoration": "none", "color": "inherit"}}, brand)]
  for l in links { items.add(el("a", {"href": l[1]}, l[0])) }
  return el("nav", {"class": "vy-nav"}, [el("div", {"class": "vy-row"}, items)])
}
public sig badge(content, kind: String = "") { return el("span", {"class": "vy-badge " + kind}, content) }
public sig alert(content, kind: String = "") { return el("div", {"class": "vy-alert " + kind, "role": "alert"}, content) }

public sig list(items, ordered: Bool = false) {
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
public sig set(key: String, value) { return {"op": "set", "key": key, "value": value} }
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

# ------------------------------------------------------------------ page
public sig css() -> String {
  return ":root{--vy-bg:#f7f8fa;--vy-surface:#fff;--vy-text:#1b1f27;--vy-muted:#667085;--vy-border:#e1e5ec;--vy-accent:#4f46e5;--vy-accent-text:#fff;--vy-danger:#d92d20;--vy-ok:#12805c;--vy-warn:#b54708;--vy-radius:10px;--vy-gap:.75rem;--vy-font:system-ui,-apple-system,\"Segoe UI\",Roboto,sans-serif}\n" +
    "@media (prefers-color-scheme:dark){:root:not([data-theme=light]){--vy-bg:#0f1218;--vy-surface:#171b24;--vy-text:#eceff4;--vy-muted:#98a2b3;--vy-border:#2a3140;--vy-accent:#818cf8;--vy-accent-text:#0f1218}}\n" +
    ":root[data-theme=dark]{--vy-bg:#0f1218;--vy-surface:#171b24;--vy-text:#eceff4;--vy-muted:#98a2b3;--vy-border:#2a3140;--vy-accent:#818cf8;--vy-accent-text:#0f1218}\n" +
    "*{box-sizing:border-box}body{margin:0;background:var(--vy-bg);color:var(--vy-text);font:16px/1.5 var(--vy-font)}\n" +
    "h1,h2,h3{line-height:1.2;margin:0}h1{font-size:1.9rem}h2{font-size:1.4rem}h3{font-size:1.1rem}p{margin:0}a{color:var(--vy-accent)}\n" +
    ".vy-container{max-width:960px;margin:0 auto;padding:1.5rem 1rem}\n" +
    ".vy-stack{display:flex;flex-direction:column;gap:var(--vy-gap)}.vy-row{display:flex;flex-wrap:wrap;align-items:center;gap:var(--vy-gap)}\n" +
    ".vy-grid{display:grid;gap:var(--vy-gap);grid-template-columns:repeat(var(--cols,2),minmax(0,1fr))}\n" +
    "@media (max-width:640px){.vy-grid{grid-template-columns:1fr}}\n" +
    ".vy-grow{flex:1}.vy-muted{color:var(--vy-muted)}.vy-center{text-align:center}\n" +
    ".vy-card{background:var(--vy-surface);border:1px solid var(--vy-border);border-radius:var(--vy-radius);padding:1rem;display:flex;flex-direction:column;gap:var(--vy-gap)}\n" +
    ".vy-nav{background:var(--vy-surface);border-bottom:1px solid var(--vy-border)}.vy-nav .vy-row{max-width:960px;margin:0 auto;padding:.75rem 1rem}.vy-brand{font-weight:700;font-size:1.1rem;margin-right:auto}\n" +
    ".vy-btn{font:inherit;cursor:pointer;border:1px solid var(--vy-border);background:var(--vy-surface);color:var(--vy-text);padding:.5rem .95rem;border-radius:8px;text-decoration:none;display:inline-block}\n" +
    ".vy-btn:hover{filter:brightness(.96)}.vy-btn:focus-visible,.vy-input:focus-visible{outline:2px solid var(--vy-accent);outline-offset:2px}\n" +
    ".vy-btn.primary{background:var(--vy-accent);color:var(--vy-accent-text);border-color:transparent}.vy-btn.danger{background:var(--vy-danger);color:#fff;border-color:transparent}.vy-btn.ghost{background:transparent}\n" +
    ".vy-btn[disabled]{opacity:.5;cursor:not-allowed}\n" +
    ".vy-field{display:flex;flex-direction:column;gap:.3rem}.vy-field label{font-weight:600;font-size:.9rem}\n" +
    ".vy-input{font:inherit;padding:.5rem .65rem;border:1px solid var(--vy-border);border-radius:8px;background:var(--vy-surface);color:var(--vy-text);width:100%}\n" +
    ".vy-error{color:var(--vy-danger);font-size:.85rem}\n" +
    ".vy-table{width:100%;border-collapse:collapse;background:var(--vy-surface);border:1px solid var(--vy-border);border-radius:var(--vy-radius);overflow:hidden}\n" +
    ".vy-table th,.vy-table td{padding:.55rem .75rem;text-align:left;border-bottom:1px solid var(--vy-border)}.vy-table th{color:var(--vy-muted);font-size:.85rem;font-weight:600}\n" +
    ".vy-badge{display:inline-block;padding:.1rem .55rem;border-radius:999px;font-size:.8rem;border:1px solid var(--vy-border)}\n" +
    ".vy-badge.ok{color:var(--vy-ok)}.vy-badge.danger{color:var(--vy-danger)}.vy-badge.warn{color:var(--vy-warn)}\n" +
    ".vy-alert{padding:.7rem .9rem;border-radius:8px;border:1px solid var(--vy-border);background:var(--vy-surface)}.vy-alert.ok{border-color:var(--vy-ok)}.vy-alert.danger{border-color:var(--vy-danger)}.vy-alert.warn{border-color:var(--vy-warn)}\n" +
    ".vy-list{margin:0;padding-left:1.2rem}.vy-hidden{display:none!important}\n"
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
    "function paint(node,scope){\n" +
    " node.querySelectorAll(\"[data-bind]\").forEach(function(n){if(inEach(n,node))return;var v=fmt(look(n.dataset.bind,scope));if(n.textContent!==v)n.textContent=v});\n" +
    " node.querySelectorAll(\"[data-show]\").forEach(function(n){if(inEach(n,node))return;n.classList.toggle(\"vy-hidden\",!test(n.dataset.show,scope))});\n" +
    " node.querySelectorAll(\"[data-class]\").forEach(function(n){if(inEach(n,node))return;var c=JSON.parse(n.dataset.class);for(var k in c)n.classList.toggle(c[k],test(k,scope))});\n" +
    " node.querySelectorAll(\"[data-disabled]\").forEach(function(n){if(inEach(n,node))return;n.disabled=test(n.dataset.disabled,scope)});\n" +
    " node.querySelectorAll(\"[data-model]\").forEach(function(n){if(inEach(n,node))return;var v=get(S,n.dataset.model);\n" +
    "  if(n.type===\"checkbox\")n.checked=!!v;else if(document.activeElement!==n&&n.value!==fmt(v))n.value=fmt(v)});\n" +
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
    " w.querySelectorAll(\"[data-show]\").forEach(function(n){n.classList.toggle(\"vy-hidden\",!test(n.dataset.show,scope))});\n" +
    " w.querySelectorAll(\"[data-class]\").forEach(function(n){var c=JSON.parse(n.dataset.class);for(var k in c)n.classList.toggle(c[k],test(k,scope))})}\n" +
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
    " case\"navigate\":location.href=a.url;break}\n" +
    " return Promise.resolve()}\n" +
    "function handler(sel,attr,evt,pick){root.addEventListener(evt,function(e){var n=e.target.closest(sel);if(!n)return;if(pick)pick(n,e)})}\n" +
    "root.addEventListener(\"click\",function(e){var n=e.target.closest(\"[data-on-click]\");if(!n)return;if(n.tagName===\"A\"&&!n.dataset.onClick)return;e.preventDefault();\n" +
    " var it=n.closest(\".vy-item\"),ctx=it?{index:Number(it.dataset.index)}:null;run(JSON.parse(n.dataset.onClick),ctx).then(render)});\n" +
    "root.addEventListener(\"input\",function(e){var n=e.target.closest(\"[data-model]\");if(!n)return;put(S,n.dataset.model,n.type===\"checkbox\"?n.checked:(n.type===\"number\"&&n.value!==\"\"?Number(n.value):n.value));render()});\n" +
    "root.addEventListener(\"change\",function(e){var n=e.target.closest(\"[data-model]\");if(!n||n.tagName!==\"SELECT\"&&n.type!==\"checkbox\")return;put(S,n.dataset.model,n.type===\"checkbox\"?n.checked:n.value);render()});\n" +
    "root.addEventListener(\"submit\",function(e){var f=e.target.closest(\"form[data-on-submit]\");if(!f)return;e.preventDefault();run(JSON.parse(f.dataset.onSubmit),null).then(render)});\n" +
    "window.vy={state:S,render:render,run:run};\n" +
    "render();\n" +
    "})();\n"
}

# Theme overrides, e.g. {"accent": "#0ea5e9", "radius": "4px", "font": "Georgia, serif"}.
sig theme_css(theme) -> String {
  if theme == null || len(theme) == 0 { return "" }
  var out = ":root{"
  for key in theme.keys() { out = out + "--vy-" + str(key) + ":" + str(theme[key]) + ";" }
  return out + "}"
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
