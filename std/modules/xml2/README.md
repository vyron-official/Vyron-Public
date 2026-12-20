# xml2

XML parsing via libxml2 into an Element tree, plus an XML writer.

```
import xml2
```

xml2 - XML parsing through libxml2, plus a pure-Vyron tree API and writer.

  import xml2
  var doc = xml2.parse("<cfg v='1'><item id='a'>x</item><item id='b'>y</item></cfg>")
  println(doc.name, doc.attr("v"))                       # cfg 1
  for item in doc.all("item") { println(item.attr("id") + "=" + item.text) }
  println(doc.find("item").text)                        # x
  var out = xml2.element("note", {"to": "me"}, "hi")
  out.add_child(xml2.element("b", {}, "bold"))
  println(out.render(2))

Malformed XML throws RuntimeException("xml2: ..."). Parsed trees are plain
Element objects (libxml2 memory is released before parse() returns).
Use `var` (not `let`) for trees you modify.

## Public API

- `public sig escape(text: String, attribute: Bool = false) -> String`
- `public class Element`
- `public sig element(name: String, attrs = {}, text: String = "") -> Element`
- `public sig parse(text: String) -> Element`
- `public sig try_parse(text: String, fallback = null)`
- `public sig serialize(root: Element, indent: Int = 2) -> String`
