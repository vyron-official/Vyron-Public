# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package vycompose

# vycompose - build web UIs the Jetpack Compose way.
#
#   import vycompose
#   import vyra
#
#   var app = vycompose.app("Counter")
#   app.theme("emerald")                                         # one color -> full light/dark theme
#   app.page("/", (c) => {
#     c.State("count", 0)                                        # remember { mutableStateOf(0) }
#     c.TopAppBar("Counter")
#     c.Column((k) => {
#       k.Text("Counter", "display")
#       k.Row((r) => {
#         r.Button("-", vyra.dec("count"), "tonal")
#         r.Text("Clicked {count} times")
#         r.Button("+", vyra.inc("count"), "primary")
#       }, arrangement = Arrangement.Center)
#     }, modifier = Modifier().fillMaxWidth().padding(vertical = 32), alignment = Alignment.Center)
#   })
#   app.run(8080)
#
# vyra is the UI framework (design system, components, theme, runtime); vycompose is the declarative
# builder on top: Composer (the scope `c`), Modifier, Colors, Shapes, Arrangement, Alignment, Typography,
# Scaffold / TopAppBar / Tabs / Dialog / LazyColumn ... and App (pages, actions, theme, server).

import vyra
import web
import json
import math
import os

# ------------------------------------------------------------------ units
public sig dp(value) -> String { return vyra.px(value) }
public sig percent(value) -> String { return str(value) + "%" }

sig is_modifier(m) -> Bool {
  if m == null { return false }
  return type_name(m).ends_with("ModifierBuilder")
}

sig css_of(c) -> String {
  if c == null { return "" }
  if is_string(c) { return c }
  if is_modifier(c) { return "" }
  return c.css()
}

sig is_list(v) -> Bool { return type_name(v).starts_with("array") }

sig pct(f) -> String { return str(math.floor(f * 100)) + "%" }

# ------------------------------------------------------------------ Color / Colors
public sig Color(value) { return vyra.color(value) }
public sig rgb(r: Int, g: Int, b: Int, a = 1.0) { return vyra.rgb(r, g, b, a) }
public sig hsl(h, s, l, a = 1.0) { return vyra.hsl(h, s, l, a) }

# Colors.Primary follows the active theme (and dark mode); the rest is a Tailwind-like palette.
class ColorSet {
  public static var Primary = vyra.token("accent")
  public static var OnPrimary = vyra.token("accent-text")
  public static var PrimaryContainer = vyra.token("accent").alpha(0.13)
  public static var Background = vyra.token("bg")
  public static var Surface = vyra.token("surface")
  public static var SurfaceVariant = vyra.token("surface-2")
  public static var OnSurface = vyra.token("text")
  public static var OnSurfaceVariant = vyra.token("muted")
  public static var Outline = vyra.token("border")
  public static var Error = vyra.token("danger")
  public static var Success = vyra.token("ok")
  public static var Warning = vyra.token("warn")
  public static var Info = vyra.token("info")
  public static var Transparent = vyra.color("transparent")
  public static var White = vyra.color("#ffffff")
  public static var Black = vyra.color("#000000")
  public static var Gray = vyra.color("#64748b")
  public static var LightGray = vyra.color("#e2e8f0")
  public static var DarkGray = vyra.color("#1e293b")
  public static var Red = vyra.color("#ef4444")
  public static var Orange = vyra.color("#f97316")
  public static var Amber = vyra.color("#f59e0b")
  public static var Yellow = vyra.color("#eab308")
  public static var Lime = vyra.color("#84cc16")
  public static var Green = vyra.color("#22c55e")
  public static var Emerald = vyra.color("#10b981")
  public static var Teal = vyra.color("#14b8a6")
  public static var Cyan = vyra.color("#06b6d4")
  public static var Sky = vyra.color("#0ea5e9")
  public static var Blue = vyra.color("#3b82f6")
  public static var Indigo = vyra.color("#6366f1")
  public static var Violet = vyra.color("#8b5cf6")
  public static var Purple = vyra.color("#a855f7")
  public static var Fuchsia = vyra.color("#d946ef")
  public static var Pink = vyra.color("#ec4899")
  public static var Rose = vyra.color("#f43f5e")
}
public let Colors = ColorSet.blank

# ------------------------------------------------------------------ Shapes
public class Shape {
  public var radius: String = "0"
  init(radius: String = "0") { this.radius = radius }
}
public sig RoundedCornerShape(size) -> Shape { return new Shape(vyra.px(size)) }

class ShapeSet {
  public static var Square = new Shape("0")
  public static var ExtraSmall = new Shape("4px")
  public static var Small = new Shape("8px")
  public static var Medium = new Shape("12px")
  public static var Large = new Shape("20px")
  public static var ExtraLarge = new Shape("28px")
  public static var Circle = new Shape("50%")
  public static var Pill = new Shape("999px")
}
public let Shapes = ShapeSet.blank

# ------------------------------------------------------------------ Arrangement / Alignment / Typography
class ArrangementSet {
  public static var Start = "flex-start"
  public static var Center = "center"
  public static var End = "flex-end"
  public static var SpaceBetween = "space-between"
  public static var SpaceAround = "space-around"
  public static var SpaceEvenly = "space-evenly"
}
public let Arrangement = ArrangementSet.blank

class AlignmentSet {
  public static var Start = "flex-start"
  public static var Top = "flex-start"
  public static var Center = "center"
  public static var CenterVertically = "center"
  public static var CenterHorizontally = "center"
  public static var End = "flex-end"
  public static var Bottom = "flex-end"
  public static var Stretch = "stretch"
  public static var Baseline = "baseline"
}
public let Alignment = AlignmentSet.blank

class TypographySet {
  public static var Display = "display"
  public static var H1 = "h1"
  public static var H2 = "h2"
  public static var H3 = "h3"
  public static var H4 = "h4"
  public static var Lead = "lead"
  public static var Body = "body"
  public static var Muted = "muted"
  public static var Caption = "caption"
  public static var Label = "label"
  public static var Overline = "overline"
  public static var Code = "code"
  public static var Bold = "bold"
}
public let Typography = TypographySet.blank

class FontWeightSet {
  public static var Light = "300"
  public static var Normal = "400"
  public static var Medium = "500"
  public static var SemiBold = "600"
  public static var Bold = "700"
  public static var ExtraBold = "800"
  public static var Black = "900"
}
public let FontWeight = FontWeightSet.blank

# ------------------------------------------------------------------ Modifier
# Immutable, chainable styling like Compose's Modifier:
#   Modifier().fillMaxWidth().padding(16).background(Colors.Primary).clip(Shapes.Medium)
public class ModifierBuilder {
  public var css: Dict = {}
  public var cls: Dict = {}
  public var attrs: Dict = {}

  init() {}

  sig copy() -> ModifierBuilder {
    var m = new ModifierBuilder()
    for k in this.css.keys() { m.css[k] = this.css[k] }
    for k in this.cls.keys() { m.cls[k] = this.cls[k] }
    for k in this.attrs.keys() { m.attrs[k] = this.attrs[k] }
    return m
  }

  sig with_css(key: String, value) -> ModifierBuilder {
    var m = this.copy()
    m.css[key] = str(value)
    return m
  }

  sig with_edges(prop: String, all, horizontal, vertical, top, right, bottom, left) -> ModifierBuilder {
    var m = this.copy()
    if all != null { m.css[prop] = vyra.px(all) }
    if horizontal != null {
      m.css[prop + "-left"] = vyra.px(horizontal)
      m.css[prop + "-right"] = vyra.px(horizontal)
    }
    if vertical != null {
      m.css[prop + "-top"] = vyra.px(vertical)
      m.css[prop + "-bottom"] = vyra.px(vertical)
    }
    if top != null { m.css[prop + "-top"] = vyra.px(top) }
    if right != null { m.css[prop + "-right"] = vyra.px(right) }
    if bottom != null { m.css[prop + "-bottom"] = vyra.px(bottom) }
    if left != null { m.css[prop + "-left"] = vyra.px(left) }
    return m
  }

  # ---- spacing
  public sig padding(all = null, horizontal = null, vertical = null, top = null, right = null, bottom = null, left = null) -> ModifierBuilder {
    return this.with_edges("padding", all, horizontal, vertical, top, right, bottom, left)
  }
  public sig margin(all = null, horizontal = null, vertical = null, top = null, right = null, bottom = null, left = null) -> ModifierBuilder {
    return this.with_edges("margin", all, horizontal, vertical, top, right, bottom, left)
  }

  # ---- size
  public sig width(value) -> ModifierBuilder { return this.with_css("width", vyra.px(value)) }
  public sig height(value) -> ModifierBuilder { return this.with_css("height", vyra.px(value)) }
  public sig size(w, h = null) -> ModifierBuilder {
    var m = this.with_css("width", vyra.px(w))
    return m.with_css("height", vyra.px(h == null ? w : h))
  }
  public sig fillMaxWidth(fraction = 1.0) -> ModifierBuilder { return this.with_css("width", pct(fraction)) }
  public sig fillMaxHeight(fraction = 1.0) -> ModifierBuilder { return this.with_css("height", pct(fraction)) }
  public sig fillMaxSize() -> ModifierBuilder { return this.with_css("width", "100%").with_css("height", "100%") }
  public sig widthIn(min = null, max = null) -> ModifierBuilder {
    var m = this.copy()
    if min != null { m.css["min-width"] = vyra.px(min) }
    if max != null { m.css["max-width"] = vyra.px(max) }
    return m
  }
  public sig heightIn(min = null, max = null) -> ModifierBuilder {
    var m = this.copy()
    if min != null { m.css["min-height"] = vyra.px(min) }
    if max != null { m.css["max-height"] = vyra.px(max) }
    return m
  }
  public sig aspectRatio(ratio) -> ModifierBuilder { return this.with_css("aspect-ratio", ratio) }
  public sig weight(w = 1) -> ModifierBuilder { return this.with_css("flex", str(w) + " 1 0") }
  public sig align(alignment) -> ModifierBuilder { return this.with_css("align-self", alignment) }

  # ---- looks
  public sig background(color) -> ModifierBuilder { return this.with_css("background", css_of(color)) }
  public sig gradient(start, end,  angle: Int = 135) -> ModifierBuilder {
    return this.with_css("background", "linear-gradient(" + str(angle) + "deg," + css_of(start) + "," + css_of(end) + ")")
  }
  public sig clip(shape) -> ModifierBuilder {
    var m = this.with_css("border-radius", is_string(shape) ? shape : shape.radius)
    return m.with_css("overflow", "hidden")
  }
  public sig border(width = 1, color = null, shape = null) -> ModifierBuilder {
    var m = this.with_css("border", vyra.px(width) + " solid " + (color == null ? "var(--vy-border)" : css_of(color)))
    if shape != null { m = m.with_css("border-radius", is_string(shape) ? shape : shape.radius) }
    return m
  }
  public sig shadow(elevation: Int = 4) -> ModifierBuilder {
    let e = str(elevation)
    return this.with_css("box-shadow", "0 " + e + "px " + str(elevation * 3) + "px -" + str(math.floor(elevation / 2)) + "px rgba(15,23,42,.22)")
  }
  public sig alpha(a) -> ModifierBuilder { return this.with_css("opacity", a) }
  public sig rotate(degrees) -> ModifierBuilder { return this.with_css("transform", "rotate(" + str(degrees) + "deg)") }
  public sig scale(factor) -> ModifierBuilder { return this.with_css("transform", "scale(" + str(factor) + ")") }
  public sig offset(x = 0, y = 0) -> ModifierBuilder { return this.with_css("transform", "translate(" + vyra.px(x) + "," + vyra.px(y) + ")") }
  public sig blur(radius = 8) -> ModifierBuilder { return this.with_css("filter", "blur(" + vyra.px(radius) + ")") }
  public sig glass() -> ModifierBuilder { return this.cssClass("vy-card glass") }
  public sig zIndex(z: Int) -> ModifierBuilder { return this.with_css("z-index", z).with_css("position", "relative") }
  public sig sticky(top = 0) -> ModifierBuilder { return this.with_css("position", "sticky").with_css("top", vyra.px(top)) }
  public sig overflowAuto() -> ModifierBuilder { return this.with_css("overflow", "auto") }
  public sig gradientText() -> ModifierBuilder { return this.cssClass("vy-gradient-text") }

  # ---- behaviour
  public sig clickable(action) -> ModifierBuilder {
    var m = this.copy()
    m.attrs["data-on-click"] = json.stringify(action)
    m.css["cursor"] = "pointer"
    return m
  }
  public sig hoverLift() -> ModifierBuilder { return this.cssClass("vy-lift") }
  public sig animateIn() -> ModifierBuilder { return this.cssClass("vy-reveal") }
  public sig tooltip(text: String) -> ModifierBuilder { return this.attr("data-tip", text) }

  # ---- escape hatches
  public sig style(values) -> ModifierBuilder {
    var m = this.copy()
    for k in values.keys() { m.css[k] = str(values[k]) }
    return m
  }
  public sig cssClass(names: String) -> ModifierBuilder {
    var m = this.copy()
    m.cls[names] = true
    return m
  }
  public sig attr(key: String, value) -> ModifierBuilder {
    var m = this.copy()
    m.attrs[key] = value
    return m
  }
  public sig id(value: String) -> ModifierBuilder { return this.attr("id", value) }
}

public sig Modifier() -> ModifierBuilder { return new ModifierBuilder() }
public sig modifier() -> ModifierBuilder { return new ModifierBuilder() }

# Apply a Modifier (or a plain CSS Dict) to a vyra node.
public sig apply(node, m) {
  if m == null { return node }
  if is_modifier(m) {
    var out = node
    if len(m.css) > 0 { out = vyra.style(out, m.css) }
    if len(m.cls) > 0 { out = vyra.classes(out, " ".join(m.cls.keys())) }
    if len(m.attrs) > 0 { out = vyra.with_attrs(out, m.attrs) }
    return out
  }
  if type_name(m) == "dict" && len(m) > 0 { return vyra.style(node, m) }
  return node
}

# ------------------------------------------------------------------ actions (also available as vyra.*)
public sig inc(key: String, by: Int = 1) { return vyra.inc(key, by) }
public sig dec(key: String, by: Int = 1) { return vyra.dec(key, by) }
public sig assign(key: String, value) { return vyra.set(key, value) }
public sig toggle(key: String) { return vyra.toggle(key) }
public sig push(key: String, from_key: String, as_field: String = "", extra = {}) { return vyra.push(key, from_key, as_field, extra) }
public sig remove(key: String) { return vyra.remove(key) }
public sig toggle_item(key: String, field: String) { return vyra.toggle_item(key, field) }
public sig post(url: String, send, into: String = "", then = null) { return vyra.post(url, send, into, then) }
public sig navigate(url: String) { return vyra.navigate(url) }
public sig seq(actions) { return actions }
public sig toast(message: String, kind: String = "", ms: Int = 3200) { return vyra.toast(message, kind, ms) }
public sig toggle_theme() { return vyra.set_theme("toggle") }
public sig copy_text(text: String) { return vyra.clipboard(text) }
public sig scroll_to(selector: String) { return vyra.scroll_to(selector) }
public sig open_dialog(key: String) { return vyra.set(key, true) }
public sig close_dialog(key: String) { return vyra.set(key, false) }

# ------------------------------------------------------------------ Composer (the scope `c`)
public class Composer {
  public var kids = []
  public var ctx = null
  public var request = null
  public var bleed = false

  init(ctx) {
    this.ctx = ctx
    this.request = ctx.request
  }

  sig ensure(key: String, initial) {
    if !this.ctx.state.has(key) { this.ctx.state[key] = initial }
  }

  sig text_of(value) { return vyra.live_text(value, this.ctx.state) }

  sig build(content) {
    var inner = new Composer(this.ctx)
    content(inner)
    return inner.kids
  }

  # Escape hatch: add any vyra node.
  public sig add(node, modifier = null) {
    var out = apply(node, modifier)
    this.kids.add(out)
    return out
  }

  # ---- page and state
  public sig State(key: String, initial) { this.ctx.state[key] = initial }
  public sig Title(text: String) { this.ctx.title = text }
  public sig FullWidth() { this.bleed = true }
  public sig Html(markup: String) { return this.add(vyra.raw(markup)) }

  # ---- text
  # style: display h1 h2 h3 h4 lead body muted caption label overline code bold (see Typography)
  public sig Text(content, style: String = "body", modifier = null, toggles = {}, color = null, size = null, weight = null, align = null) {
    var tag = "p"
    var cls = ""
    if style == "display" { tag = "h1"
      cls = "vy-display" }
    if style == "h1" || style == "title" { tag = "h1" }
    if style == "h2" || style == "subtitle" { tag = "h2" }
    if style == "h3" { tag = "h3" }
    if style == "h4" { tag = "h4" }
    if style == "lead" { cls = "vy-lead" }
    if style == "muted" { cls = "vy-muted" }
    if style == "caption" { tag = "span"
      cls = "vy-caption" }
    if style == "overline" { tag = "span"
      cls = "vy-overline" }
    if style == "label" { tag = "span" }
    if style == "bold" { tag = "strong" }
    if style == "code" { tag = "code" }
    var attrs: Dict = {}
    if cls != "" { attrs["class"] = cls }
    var css: Dict = {}
    if color != null { css["color"] = css_of(color) }
    if size != null { css["font-size"] = vyra.px(size) }
    if weight != null { css["font-weight"] = str(weight) }
    if align != null { css["text-align"] = align }
    var node = vyra.el(tag, attrs, this.text_of(content))
    if len(css) > 0 { node = vyra.style(node, css) }
    if len(toggles) > 0 { node = vyra.class_if(node, toggles) }
    return this.add(node, modifier)
  }
  public sig Link(label, href: String, modifier = null) { return this.add(vyra.link(href, this.text_of(label)), modifier) }
  public sig Code(text: String) { return this.add(vyra.code_block(text)) }
  public sig Kbd(text: String) { return this.add(vyra.kbd(text)) }

  # ---- layout
  sig flex(kind: String, content, modifier, gap, arrangement, alignment, wrap) {
    var node = kind == "row" ? vyra.row(this.build(content)) : vyra.stack(this.build(content))
    var mod = modifier
    var spacing = gap
    if is_string(modifier) {
      mod = null
      if modifier != "" { spacing = modifier }
    }
    var css: Dict = {}
    if spacing != null { css["--vy-gap"] = vyra.px(spacing) }
    if arrangement != null { css["justify-content"] = arrangement }
    if alignment != null { css["align-items"] = alignment }
    if wrap == false { css["flex-wrap"] = "nowrap" }
    if len(css) > 0 { node = vyra.style(node, css) }
    return this.add(node, mod)
  }
  public sig Column(content, modifier = null, gap = null, arrangement = null, alignment = null) {
    return this.flex("column", content, modifier, gap, arrangement, alignment, true)
  }
  public sig Row(content, modifier = null, gap = null, arrangement = null, alignment = null, wrap: Bool = true) {
    return this.flex("row", content, modifier, gap, arrangement, alignment, wrap)
  }
  # Centers its content horizontally and vertically.
  public sig Center(content, modifier = null) {
    return this.add(vyra.el("div", {"class": "vy-box", "style": {"display": "flex", "justify-content": "center", "align-items": "center", "text-align": "center"}}, this.build(content)), modifier)
  }
  public sig Box(content, modifier = null) { return this.add(vyra.el("div", {"class": "vy-box"}, this.build(content)), modifier) }
  # Centered page-width column. width: "" (default), "narrow" or "wide".
  public sig Container(content, modifier = null, width: String = "") {
    return this.add(vyra.el("div", {"class": "vy-container vy-stack " + width}, this.build(content)), modifier)
  }
  public sig Section(content, modifier = null) {
    return this.add(vyra.el("section", {"class": "vy-section"}, [vyra.el("div", {"class": "vy-container vy-stack"}, this.build(content))]), modifier)
  }
  public sig Grid(columns: Int, content, modifier = null, gap = null, compactColumns: Int = 1) {
    var node = vyra.style(vyra.grid(columns, this.build(content)), {"--cols-sm": str(compactColumns)})
    if gap != null { node = vyra.style(node, {"--vy-gap": vyra.px(gap)}) }
    return this.add(node, modifier)
  }
  # Responsive grid: as many columns as fit, each at least minWidth.
  public sig AutoGrid(content, minWidth = 240, modifier = null, gap = null) {
    var node = vyra.el("div", {"class": "vy-grid auto", "style": {"--min": vyra.px(minWidth)}}, this.build(content))
    if gap != null { node = vyra.style(node, {"--vy-gap": vyra.px(gap)}) }
    return this.add(node, modifier)
  }
  public sig Spacer(size = null) {
    if size == null { return this.add(vyra.spacer()) }
    return this.add(vyra.el("div", {"style": {"width": vyra.px(size), "height": vyra.px(size), "flex": "none"}}, []))
  }
  public sig Divider(modifier = null) { return this.add(vyra.hr(), modifier) }

  # ---- surfaces
  # variant: "" (outlined, default) "elevated" "filled" "outlined" "glass" "interactive"
  public sig Card(content, title: String = "", variant: String = "elevated", modifier = null, onClick = null) {
    var node = vyra.card(title, this.build(content))
    var cls = variant
    var mod = modifier
    if type_name(variant) == "dict" || is_modifier(variant) {
      mod = variant
      cls = "elevated"
    }
    if onClick != null {
      cls = cls + " interactive"
      node = vyra.with_attrs(node, {"data-on-click": json.stringify(onClick)})
    }
    return this.add(vyra.classes(node, cls), mod)
  }
  public sig ElevatedCard(content, title: String = "", modifier = null, onClick = null) { return this.Card(content, title, "elevated", modifier, onClick) }
  public sig OutlinedCard(content, title: String = "", modifier = null, onClick = null) { return this.Card(content, title, "outlined", modifier, onClick) }
  public sig FilledCard(content, title: String = "", modifier = null, onClick = null) { return this.Card(content, title, "filled", modifier, onClick) }
  public sig Surface(content, modifier = null, color = null) {
    var node = vyra.el("div", {"class": "vy-stack", "style": {"background": css_of(color == null ? Colors.Surface : color)}}, this.build(content))
    return this.add(node, modifier)
  }

  # ---- buttons: variant primary tonal outline text ghost danger gradient; size "" sm lg
  public sig Button(label, action = null, variant: String = "", modifier = null, disabled: String = "", icon: String = "", size: String = "", shape = null) {
    var inner = []
    if icon != "" { inner.add(vyra.icon(icon)) }
    inner.add(this.text_of(label))
    var node = vyra.button(inner, action, (variant + " " + size).trim())
    if disabled != "" { node = vyra.disabled_if(node, disabled) }
    if shape != null { node = vyra.style(node, {"border-radius": shape.radius}) }
    return this.add(node, modifier)
  }
  public sig FilledButton(label, action = null, modifier = null, icon: String = "") { return this.Button(label, action, "primary", modifier, "", icon) }
  public sig TonalButton(label, action = null, modifier = null, icon: String = "") { return this.Button(label, action, "tonal", modifier, "", icon) }
  public sig OutlinedButton(label, action = null, modifier = null, icon: String = "") { return this.Button(label, action, "outline", modifier, "", icon) }
  public sig TextButton(label, action = null, modifier = null, icon: String = "") { return this.Button(label, action, "text", modifier, "", icon) }
  public sig GradientButton(label, action = null, modifier = null, icon: String = "") { return this.Button(label, action, "gradient", modifier, "", icon) }
  public sig IconButton(icon: String, action = null, label: String = "", modifier = null) {
    var attrs = {"class": "vy-btn ghost icon", "type": "button", "aria-label": label == "" ? icon : label}
    if label != "" { attrs["data-tip"] = label }
    if action != null { attrs["data-on-click"] = json.stringify(action) }
    return this.add(vyra.el("button", attrs, [vyra.icon(icon)]), modifier)
  }
  public sig FloatingActionButton(icon: String, action = null, label: String = "") { return this.add(vyra.fab(icon, action, label)) }
  public sig ThemeToggle() { return this.add(vyra.theme_toggle()) }
  public sig Chip(label, action = null, selected: String = "", modifier = null) { return this.add(vyra.chip(this.text_of(label), action, selected), modifier) }

  # ---- inputs (bound to a state key; declared automatically)
  public sig TextField(key: String, label: String = "", placeholder: String = "", type: String = "text", hint: String = "", modifier = null) {
    this.ensure(key, "")
    var opts = {"type": type}
    if placeholder != "" { opts["placeholder"] = placeholder }
    if hint != "" { opts["hint"] = hint }
    return this.add(vyra.input_bound(key, label, opts), modifier)
  }
  public sig PasswordField(key: String, label: String = "Password", modifier = null) { return this.TextField(key, label, "", "password", "", modifier) }
  public sig TextArea(key: String, label: String = "", rows: Int = 4, placeholder: String = "", modifier = null) {
    this.ensure(key, "")
    return this.add(vyra.textarea_bound(key, label, rows, placeholder), modifier)
  }
  public sig SearchField(key: String, placeholder: String = "Search", modifier = null) {
    this.ensure(key, "")
    return this.add(vyra.search_bound(key, placeholder), modifier)
  }
  public sig Checkbox(key: String, label: String, modifier = null) {
    this.ensure(key, false)
    return this.add(vyra.el("label", {"class": "vy-check"}, [vyra.el("input", {"type": "checkbox", "data-model": key, "name": key}, []), vyra.el("span", {}, label)]), modifier)
  }
  public sig Switch(key: String, label: String = "", modifier = null) {
    this.ensure(key, false)
    return this.add(vyra.switch_bound(key, label), modifier)
  }
  public sig Slider(key: String, label: String = "", min = 0, max = 100, step = 1, modifier = null) {
    this.ensure(key, min)
    return this.add(vyra.slider_bound(key, label, min, max, step), modifier)
  }
  public sig RadioGroup(key: String, options, label: String = "", modifier = null) {
    this.ensure(key, is_list(options[0]) ? options[0][0] : options[0])
    return this.add(vyra.radio_bound(key, label, options), modifier)
  }
  public sig Dropdown(key: String, options, label: String = "", modifier = null) {
    this.ensure(key, is_list(options[0]) ? options[0][0] : options[0])
    return this.add(vyra.select_bound(key, label, options), modifier)
  }
  public sig Form(content, action, modifier = null) { return this.add(vyra.form_bound(this.build(content), action), modifier) }
  public sig ErrorBanner() { return this.add(vyra.error_banner()) }


  # ---- display
  public sig Icon(name: String, size = "", color = null) {
    var node = vyra.icon(name, size)
    if color != null { node = vyra.style(node, {"color": css_of(color)}) }
    return this.add(node)
  }
  public sig IconBox(name: String) { return this.add(vyra.iconbox(name)) }
  public sig Image(src: String, alt: String = "", modifier = null) { return this.add(vyra.image(src, alt), modifier) }
  public sig Avatar(name: String = "", src: String = "", size = 40) { return this.add(vyra.avatar(name, src, size)) }
  public sig Badge(text, kind: String = "", modifier = null) { return this.add(vyra.badge(this.text_of(text), kind), modifier) }
  public sig Alert(text, kind: String = "", modifier = null) { return this.add(vyra.alert(this.text_of(text), kind), modifier) }
  public sig Progress(value, modifier = null) { return this.add(vyra.progress(value), modifier) }
  public sig Spinner() { return this.add(vyra.spinner()) }
  public sig Skeleton(width = "100%", height = "1rem") { return this.add(vyra.skeleton(width, height)) }
  public sig Breadcrumb(items) { return this.add(vyra.breadcrumb(items)) }
  public sig Bullets(items, ordered: Bool = false) { return this.add(vyra.bullets(items, ordered)) }
  public sig Table(headers, rows, modifier = null) {
    return this.add(vyra.el("div", {"class": "vy-scroll-x"}, [vyra.table(headers, rows)]), modifier)
  }
  public sig Stat(label: String, value, delta: String = "") { return this.add(vyra.stat(label, this.text_of(value), delta)) }
  public sig Tooltip(content, text: String) { return this.add(vyra.tooltip(vyra.el("span", {}, this.build(content)), text)) }
  # leading / trailing: icon names; use trailingText for a value
  public sig ListItem(title, subtitle = "", leadingIcon: String = "", trailingText = "", onClick = null) {
    var lead = null
    if leadingIcon != "" { lead = vyra.iconbox(leadingIcon) }
    var trail = null
    if str(trailingText) != "" { trail = vyra.el("span", {"class": "vy-muted"}, this.text_of(trailingText)) }
    return this.add(vyra.list_item(this.text_of(title), this.text_of(subtitle), lead, trail, onClick))
  }
  public sig ListBox(content, modifier = null) { return this.add(vyra.list_box(this.build(content)), modifier) }

  # ---- conditions and lists
  # ShowIf("count>4", (k) => {...}): like `if (count > 4) { ... }`
  public sig ShowIf(expr: String, content, modifier = null) { return this.add(vyra.show_if(expr, vyra.el("div", {"class": "vy-stack"}, this.build(content))), modifier) }
  # ForEach("todos", (i) => { i.Text("{item.text}") }, "Nothing yet"): like LazyColumn { items(todos) { ... } }
  public sig ForEach(key: String, content, empty: String = "", modifier = null) {
    this.ensure(key, [])
    return this.add(vyra.each(key, vyra.el("div", {"class": "vy-stack"}, this.build(content)), empty), modifier)
  }
  public sig LazyColumn(key: String, content, empty: String = "", modifier = null) { return this.ForEach(key, content, empty, modifier) }
  public sig LazyRow(key: String, content, empty: String = "", modifier = null) {
    this.ensure(key, [])
    var node = vyra.each(key, vyra.el("div", {"class": "vy-stack"}, this.build(content)), empty)
    node = vyra.style(node, {"flex-direction": "row", "flex-wrap": "wrap"})
    return this.add(node, modifier)
  }

  # ---- navigation and structure
  # actions(r): extra widgets at the right of the bar (a theme toggle is added unless themeToggle=false)
  public sig TopAppBar(title: String, links = [], actions = null, active: String = "", themeToggle: Bool = true, logo: Bool = true) {
    var extras = []
    if actions != null { extras = this.build(actions) }
    return this.add(vyra.appbar(title, links, {"extras": extras, "active": active, "theme_toggle": themeToggle, "logo": logo}))
  }
  public sig BottomBar(items, active: String = "") { return this.add(vyra.bottombar(items, active)) }
  public sig Footer(text: String, links = []) { return this.add(vyra.footer(text, links)) }

  # Page skeleton: topBar / content / bottomBar / floatingActionButton / footer are lambdas taking a Composer.
  public sig Scaffold(content, topBar = null, bottomBar = null, floatingActionButton = null, footer = null, width: String = "") {
    this.bleed = true
    var parts = []
    if topBar != null { for n in this.build(topBar) { parts.add(n) } }
    parts.add(vyra.el("main", {"class": "vy-main vy-container vy-stack " + width}, this.build(content)))
    if footer != null { for n in this.build(footer) { parts.add(n) } }
    if bottomBar != null { for n in this.build(bottomBar) { parts.add(n) } }
    if floatingActionButton != null { for n in this.build(floatingActionButton) { parts.add(n) } }
    for n in parts { this.kids.add(n) }
  }

  # labels: ["Overview", "Code"], panels: [(k) => {...}, (k) => {...}]; variant "" or "pills"
  public sig Tabs(key: String, labels, panels, variant: String = "") {
    this.ensure(key, 0)
    var built = []
    for p in panels { built.add(vyra.el("div", {"class": "vy-stack"}, this.build(p))) }
    return this.add(vyra.tabs(key, labels, built, variant))
  }
  # items: [["Question", "Answer"], ...]
  public sig Accordion(items, openFirst: Bool = false) { return this.add(vyra.accordion(items, openFirst)) }
  # Shown while state[key] is true. Open: open_dialog(key). Close: close_dialog(key) or Esc / backdrop.
  public sig Dialog(key: String, title: String, content, actions = null) {
    this.ensure(key, false)
    var acts = []
    if actions != null { acts = this.build(actions) }
    return this.add(vyra.dialog(key, title, this.build(content), acts))
  }

  # ---- marketing blocks
  public sig Hero(title: String, subtitle: String = "", actions = null, eyebrow: String = "", highlight: String = "", align: String = "") {
    var opts = {}
    if eyebrow != "" { opts["eyebrow"] = eyebrow }
    if highlight != "" { opts["highlight"] = highlight }
    if align != "" { opts["align"] = align }
    var acts = []
    if actions != null { acts = this.build(actions) }
    return this.add(vyra.hero(title, subtitle, acts, opts))
  }
  public sig Feature(icon: String, title: String, text: String) {
    return this.add(vyra.el("div", {"class": "vy-card vy-lift"}, [vyra.iconbox(icon), vyra.h3(title), vyra.el("p", {"class": "vy-muted"}, text)]))
  }
  public sig Callout(title: String, text: String, actions = null) {
    var acts = []
    if actions != null { acts = this.build(actions) }
    return this.add(vyra.callout(title, text, acts))
  }
}

# ------------------------------------------------------------------ App
# Pages, JSON actions, theme and server on top of web.App.
public class App {
  public var title: String = "Vyron"
  public var web_app = null
  public var theme_values = {}
  public var scheme: String = ""
  public var extra_css: String = ""
  public var description: String = ""
  public var icon_emoji: String = ""
  public var wrap_default: Bool = true
  public var brand: String = ""
  public var links = []

  init(title: String) {
    this.title = title
    this.web_app = web.app()
    var me = this
    this.web_app.on_not_found((req) => me.error_page(req, 404, "This page could not be found."))
    this.web_app.on_error((req, message, code) => me.error_page(req, code, message))
  }

  # Themed HTML error page (JSON for clients that ask for it). Used for 404 and for errors by default.
  public sig error_page(req, code: Int, message: String) {
    let accept = req != null && type_name(req) == "dict" && req.has("headers") ? str(req["headers"].get("accept", "")) : ""
    if accept.contains("application/json") && !accept.contains("text/html") {
      return web.json({"error": message, "status": code}, code)
    }
    var heading = code == 404 ? "Page not found" : "Something went wrong"
    var options: Dict = {"theme": this.theme_values, "extra_css": this.extra_css}
    if this.scheme != "" { options["scheme"] = this.scheme }
    if this.icon_emoji != "" { options["icon"] = this.icon_emoji }
    let body = [vyra.el("div", {"class": "vy-root"}, [vyra.container([
      vyra.el("div", {"class": "vy-stack", "style": {"align-items": "center", "text-align": "center", "padding": "96px 0"}}, [
        vyra.el("h1", {"class": "vy-display"}, str(code)),
        vyra.h2(heading),
        vyra.el("p", {"class": "vy-muted"}, message),
        vyra.link("/", "Back to home")])])])]
    return web.html(vyra.page(str(code) + " - " + this.title, body, options), code)
  }

  # Hardened server in one call: request ids, security headers, CSP, gzip, /healthz and /readyz.
  # hsts: only when the site is served over HTTPS. csp: "" uses a strict default that allows vyra's inline runtime.
  public sig production(hsts: Bool = false, csp: String = "") {
    var policy = csp
    if policy == "" {
      policy = "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data: https:; font-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; base-uri 'self'; form-action 'self'"
    }
    this.web_app.production(policy, hsts)
  }

  # Development helper: show real error messages in responses.
  public sig debug(on: Bool = true) { this.web_app.set_debug(on) }

  # Deployment helper: port from $PORT (and bind 0.0.0.0 when it is set), else the defaults.
  public sig run_from_env(default_port: Int = 8080) {
    if os.has_env("PORT") {
      this.run(int(str(os.env("PORT"))), "0.0.0.0")
    } else {
      this.run(default_port)
    }
  }

  # theme("emerald") | theme("#0ea5e9") | theme(Colors.Indigo) | theme({...tokens...}) | theme("rose", {"radius": "4px"})
  public sig theme(seed, extra = {}) {
    if type_name(seed) == "dict" { this.theme_values = seed } else { this.theme_values = vyra.theme(seed, extra) }
  }
  # Optional app bar on every page (like TopAppBar): nav("Brand", [["Home", "/"], ["About", "/about"]])
  public sig nav(brand_name: String, nav_links) {
    this.brand = brand_name
    this.links = nav_links
  }
  public sig dark() { this.scheme = "dark" }
  # Pure white page: light scheme with #ffffff background and surfaces.
  public sig white() {
    this.scheme = "light"
    this.extra_css = this.extra_css + ":root,:root[data-theme=light],:root[data-theme=dark]{--vy-bg:#ffffff;--vy-surface:#ffffff;--vy-surface-2:#f8fafc;--vy-text:#0f172a;--vy-muted:#64748b;--vy-border:#e2e8f0}html,body,.vy-root{background:#ffffff;color:#0f172a}"
  }
  # Any solid page background: app.background("#fff") or app.background(Colors.White)
  public sig background(color) {
    let value = css_of(color)
    this.extra_css = this.extra_css + ":root,:root[data-theme=light],:root[data-theme=dark]{--vy-bg:" + value + "}html,body,.vy-root{background:" + value + "}"
  }
  public sig light() { this.scheme = "light" }
  public sig css(text: String) { this.extra_css = this.extra_css + text }
  public sig describe(text: String) { this.description = text }
  public sig icon(emoji: String) { this.icon_emoji = emoji }
  # Pages are wrapped in a centered container unless you use Scaffold / FullWidth(). layout("full") turns that off.
  public sig layout(mode: String) { this.wrap_default = mode != "full" }

  # A page at `path` (supports :id / :id<int>). content(c) fills the Composer c, or returns a web response.
  public sig page(path: String, content, title: String = "") {
    var me = this
    this.web_app.on_get(path, (req) => me.render_page(req, content, title))
  }

  public sig render_page(req, content, title: String) {
    var ctx = new vyra.PageContext()
    ctx.request = req
    var root = new Composer(ctx)
    let result = content(root)
    if result != null && type_name(result) == "dict" && result.has("status") { return result }
    var body = root.kids
    if this.brand != "" {
      body = [vyra.appbar(this.brand, this.links, {"active": req.get("path", "")})] + [vyra.container(root.kids)]
    } else if !root.bleed && this.wrap_default { body = [vyra.container(root.kids)] }
    var heading = title
    if heading == "" { heading = ctx.title }
    if heading == "" { heading = this.title }
    var options: Dict = {"state": ctx.state, "theme": this.theme_values, "extra_css": this.extra_css}
    if this.scheme != "" { options["scheme"] = this.scheme }
    if this.description != "" { options["description"] = this.description }
    if this.icon_emoji != "" { options["icon"] = this.icon_emoji }
    return web.html(vyra.page(heading, [vyra.el("div", {"class": "vy-root"}, body)], options))
  }

  # JSON endpoint for post(url, [keys]): handler(data) returns a Dict merged into the page state.
  public sig action(path: String, handler) {
    this.web_app.on_post(path, (req) => {
      var data = req.get("json", {})
      if data == null { data = {} }
      return web.json(handler(data))
    })
  }
  public sig get(path: String, handler) { this.web_app.on_get(path, handler) }
  public sig post(path: String, handler) { this.web_app.on_post(path, handler) }
  public sig use(middleware_fn) { this.web_app.use(middleware_fn) }
  public sig files(prefix: String, directory: String) { this.web_app.serve_dir(prefix, directory, {"max_age": 60}) }

  # In-process request, no socket: app.request_page("/") -> {status, headers, body, ...}
  public sig request_page(path: String) { return this.web_app.get(path) }

  public sig run(port: Int = 8080, host: String = "127.0.0.1") {
    var name = this.title
    var shown = host
    if host == "0.0.0.0" { shown = "127.0.0.1" }
    try {
      this.web_app.serve(host, port, 0, (p) => {
        println("")
        println("  " + name + " is running")
        println("  Open in your browser:  http://" + shown + ":" + str(p))
        if host == "0.0.0.0" { println("  Other devices on your network: http://<this-device-ip>:" + str(p)) }
        println("  Stop with Ctrl+C")
        println("")
      })
    } catch e {
      if e.message.contains("Ctrl+C") {
        println("")
        println("  " + name + " stopped.")
      } else {
        throw e
      }
    }
  }
}

public sig app(title: String = "Vyron") -> App { return new App(title) }

# One-liner: vycompose.serve(8080, "Hello", (c) => { c.Text("Hello, World!", "display") }, "violet", white = true)
public sig serve(port: Int, title: String, content, theme = null, host: String = "127.0.0.1", white: Bool = false) {
  var a = new App(title)
  if theme != null { a.theme(theme) }
  if white { a.white() }
  a.page("/", content)
  a.run(port, host)
}

# Build nodes without a server (render with vyra.render): vycompose.compose((c) => {...}, {"count": 0})
public sig compose(content, state = {}) {
  var ctx = new vyra.PageContext()
  ctx.state = state
  var root = new Composer(ctx)
  content(root)
  return root.kids
}
