# uuid

UUID v4 generation and validation.

```
import uuid
```

uuid - RFC 4122 version-4 UUIDs from OpenSSL's secure random.

  import uuid
  println(uuid.v4())              # 3b241101-e2bb-4255-8caf-4136c566a962
  println(uuid.is_valid("..."))
  println(uuid.compact())         # 32 hex chars

## Public API

- `public sig v4() -> String`
- `public sig compact() -> String`
- `public sig is_valid(text: String) -> Bool`
