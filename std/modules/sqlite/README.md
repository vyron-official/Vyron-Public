# sqlite

SQLite databases via libsqlite3: parameterised queries, rows as dicts, transactions.

```
import sqlite
```

sqlite - SQLite databases through the staged libsqlite3.so.

  import sqlite
  let db = sqlite.open(":memory:")
  db.exec("create table users(id integer primary key, name text, score real)")
  db.exec("insert into users(name, score) values (?, ?)", ["ann", 9.5])
  for row in db.query("select * from users where score > ?", [5]) {
    println(row["name"] + " " + str(row["score"]))
  }
  println(db.scalar("select count(*) from users"))
  db.close()

Parameters ("?") accept Int, Float, Bool, String and null. Rows are Dicts keyed
by column name. Every error throws a RuntimeException carrying SQLite's message.

## Public API

- `public const OK: Int`
- `public const ROW: Int`
- `public const DONE: Int`
- `public sig version() -> String`
- `public class Database`
- `public sig open(path: String = ":memory:", read_only: Bool = false) -> Database`
- `public sig with_database(path: String, work)`
