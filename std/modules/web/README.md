# web

Routing, path parameters and JSON APIs on top of net.

```
import web
```

web - a small web framework on top of `net`: routing, path parameters,
query strings, JSON bodies and response helpers.

  import web
  var app = web.app()                                   # use var: routes are added to it

  sig hello(req) { return web.text("hello " + req["params"]["name"]) }
  sig add(req) {
    let body = req["json"]                              # parsed when Content-Type is JSON
    return web.json({"sum": body["a"] + body["b"]}, 201)
  }
  app.on_get("/hello/:name", hello)
  app.on_post("/add", add)
  app.serve("127.0.0.1", 8080)                           # blocks; app.serve(h, p, 5) stops after 5 requests

Request dict: method, path, query_string, query (Dict), params (Dict), headers
(lower-case keys), body, json (parsed body or null). Handlers return a String,
a response from web.text/json/html/redirect/status, or a {status, headers, body} Dict.
Unknown paths answer 404, known paths with the wrong method 405, and handler
exceptions 500 with the error text.

## Public API

- `public sig text(body: String, status: Int = 200)`
- `public sig html(body: String, status: Int = 200)`
- `public sig json_response(value, status: Int = 200)`
- `public sig json(value, status: Int = 200)`
- `public sig redirect(location: String, status: Int = 302)`
- `public sig status(code: Int, body: String = "")`
- `public class App`
- `public sig app() -> App`
