# curl

HTTP(S)/FTP/file transfers via libcurl: GET/POST/PUT/DELETE, JSON helpers, downloads.

```
import curl
```

curl - HTTP(S), FTP, file:// ... transfers through the staged libcurl.so.

  import curl
  let r = curl.get("https://example.com", ["Accept: text/html"])
  println(r.status)            # 200
  println(r.body)              # response text
  println(r.header("content-type"))
  let p = curl.post_json("https://httpbin.org/post", {"name": "vy"})
  println(p.json()["json"]["name"])
  curl.download("https://example.com/f.zip", "f.zip")

Network failures throw RuntimeException("curl: <libcurl message>").
HTTP error statuses (404, 500, ...) do NOT throw; check `r.ok()` / `r.status`.

## Public API

- `public sig version() -> String`
- `public class Response`
- `public sig request(method: String, url: String, body = null, headers: Any[] = [], options = {}) -> Response`
- `public sig get(url: String, headers: Any[] = [], options = {}) -> Response`
- `public sig head(url: String, headers: Any[] = [], options = {}) -> Response`
- `public sig post(url: String, body: String, headers: Any[] = [], options = {}) -> Response`
- `public sig put(url: String, body: String, headers: Any[] = [], options = {}) -> Response`
- `public sig delete(url: String, headers: Any[] = [], options = {}) -> Response`
- `public sig post_json(url: String, value, headers: Any[] = [], options = {}) -> Response`
- `public sig get_json(url: String, headers: Any[] = [], options = {})`
- `public sig download(url: String, path: String, options = {}) -> Int`
- `public sig escape(text: String) -> String`
- `public sig query_string(params) -> String`
