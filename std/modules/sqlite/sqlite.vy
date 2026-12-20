# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package sqlite

# sqlite - SQLite databases through the staged libsqlite3.so.
#
#   import sqlite
#   let db = sqlite.open(":memory:")
#   db.exec("create table users(id integer primary key, name text, score real)")
#   db.exec("insert into users(name, score) values (?, ?)", ["ann", 9.5])
#   for row in db.query("select * from users where score > ?", [5]) {
#     println(row["name"] + " " + str(row["score"]))
#   }
#   println(db.scalar("select count(*) from users"))
#   db.close()
#
# Parameters ("?") accept Int, Float, Bool, String and null. Rows are Dicts keyed
# by column name. Every error throws a RuntimeException carrying SQLite's message.

import ffi
import exception

public const OK: Int = 0
public const ROW: Int = 100
public const DONE: Int = 101

class SqliteApi {
  public var lib: ffi.Library
  public var open_v2: ffi.Func
  public var close_v2: ffi.Func
  public var prepare: ffi.Func
  public var step: ffi.Func
  public var reset: ffi.Func
  public var finalize: ffi.Func
  public var errmsg: ffi.Func
  public var changes: ffi.Func
  public var last_rowid: ffi.Func
  public var bind_int: ffi.Func
  public var bind_double: ffi.Func
  public var bind_text: ffi.Func
  public var bind_null: ffi.Func
  public var col_count: ffi.Func
  public var col_name: ffi.Func
  public var col_type: ffi.Func
  public var col_int: ffi.Func
  public var col_double: ffi.Func
  public var col_text: ffi.Func
  public var exec_raw: ffi.Func

  init() {
    this.lib = ffi.find(["libsqlite3.so", "libsqlite3.so.0", "libsqlite3.so.3", "libsqlite3.dylib"])
    this.open_v2 = this.lib.bind("sqlite3_open_v2", "i32(cstr,ptr,i32,ptr)")
    this.close_v2 = this.lib.bind("sqlite3_close_v2", "i32(ptr)")
    this.prepare = this.lib.bind("sqlite3_prepare_v2", "i32(ptr,cstr,i32,ptr,ptr)")
    this.step = this.lib.bind("sqlite3_step", "i32(ptr)")
    this.reset = this.lib.bind("sqlite3_reset", "i32(ptr)")
    this.finalize = this.lib.bind("sqlite3_finalize", "i32(ptr)")
    this.errmsg = this.lib.bind("sqlite3_errmsg", "cstr(ptr)")
    this.changes = this.lib.bind("sqlite3_changes", "i32(ptr)")
    this.last_rowid = this.lib.bind("sqlite3_last_insert_rowid", "i64(ptr)")
    this.bind_int = this.lib.bind("sqlite3_bind_int64", "i32(ptr,i32,i64)")
    this.bind_double = this.lib.bind("sqlite3_bind_double", "i32(ptr,i32,f64)")
    this.bind_text = this.lib.bind("sqlite3_bind_text", "i32(ptr,i32,cstr,i32,i64)")
    this.bind_null = this.lib.bind("sqlite3_bind_null", "i32(ptr,i32)")
    this.col_count = this.lib.bind("sqlite3_column_count", "i32(ptr)")
    this.col_name = this.lib.bind("sqlite3_column_name", "cstr(ptr,i32)")
    this.col_type = this.lib.bind("sqlite3_column_type", "i32(ptr,i32)")
    this.col_int = this.lib.bind("sqlite3_column_int64", "i64(ptr,i32)")
    this.col_double = this.lib.bind("sqlite3_column_double", "f64(ptr,i32)")
    this.col_text = this.lib.bind("sqlite3_column_text", "cstr(ptr,i32)")
    this.exec_raw = this.lib.bind("sqlite3_exec", "i32(ptr,cstr,ptr,ptr,ptr)")
  }
}

public sig version() -> String {
  return new SqliteApi().lib.bind("sqlite3_libversion", "cstr()").call([])
}

public class Database {
  public var path: String = ""
  private var api: SqliteApi
  private var db: Int = 0
  private var opened: Bool = false

  init(path: String, read_only: Bool = false) {
    this.path = path
    this.api = new SqliteApi()
    let out = new ffi.Buffer(8)
    # READONLY=1, READWRITE|CREATE=6
    var flags = 6
    if read_only { flags = 1 }
    let rc = this.api.open_v2.call([path, out.address, flags, 0])
    this.db = out.get_ptr(0)
    out.free()
    if rc != 0 {
      var message = "cannot open '" + path + "'"
      if this.db != 0 {
        message = message + ": " + this.api.errmsg.call([this.db])
        this.api.close_v2.call([this.db])
      }
      ffi.fail("sqlite: " + message)
    }
    this.opened = true
  }

  private sig check(rc: Int, what: String) {
    if rc != 0 && rc != 100 && rc != 101 {
      ffi.fail("sqlite: " + what + ": " + this.api.errmsg.call([this.db]))
    }
  }

  private sig ensure_open() {
    if !this.opened { ffi.fail("sqlite: database is closed") }
  }

  private sig prepare_statement(sql: String) -> Int {
    this.ensure_open()
    let out = new ffi.Buffer(8)
    let rc = this.api.prepare.call([this.db, sql, -1, out.address, 0])
    let stmt = out.get_ptr(0)
    out.free()
    this.check(rc, "prepare failed")
    return stmt
  }

  private sig bind_all(stmt: Int, params: Any[]) {
    var i = 0
    while i < len(params) {
      let v = params[i]
      let index = i + 1
      var rc = 0
      if v == null {
        rc = this.api.bind_null.call([stmt, index])
      } else {
        let t = type_name(v)
        if t == "int" {
          rc = this.api.bind_int.call([stmt, index, v])
        } else if t == "float" {
          rc = this.api.bind_double.call([stmt, index, v])
        } else if t == "bool" {
          var n = 0
          if v { n = 1 }
          rc = this.api.bind_int.call([stmt, index, n])
        } else {
          rc = this.api.bind_text.call([stmt, index, str(v), -1, -1])
        }
      }
      if rc != 0 {
        this.api.finalize.call([stmt])
        ffi.fail("sqlite: cannot bind parameter " + str(index) + " (" + this.api.errmsg.call([this.db]) + ")")
      }
      i = i + 1
    }
  }

  private sig read_row(stmt: Int, names: String[]) {
    var row = {}
    var c = 0
    while c < len(names) {
      let t = this.api.col_type.call([stmt, c])
      if t == 1 {
        row[names[c]] = this.api.col_int.call([stmt, c])
      } else if t == 2 {
        row[names[c]] = this.api.col_double.call([stmt, c])
      } else if t == 5 {
        row[names[c]] = null
      } else {
        row[names[c]] = this.api.col_text.call([stmt, c])
      }
      c = c + 1
    }
    return row
  }

  # Run a statement that returns no rows. Returns the number of changed rows.
  public sig exec(sql: String, params: Any[] = []) -> Int {
    let stmt = this.prepare_statement(sql)
    this.bind_all(stmt, params)
    var rc = this.api.step.call([stmt])
    while rc == 100 {
      rc = this.api.step.call([stmt])
    }
    this.api.finalize.call([stmt])
    this.check(rc, "execute failed")
    return this.api.changes.call([this.db])
  }

  # Run several ';'-separated statements (no parameters).
  public sig script(sql: String) -> Bool {
    this.ensure_open()
    let rc = this.api.exec_raw.call([this.db, sql, 0, 0, 0])
    this.check(rc, "script failed")
    return true
  }

  # All rows as an array of Dicts.
  public sig query(sql: String, params: Any[] = []) {
    let stmt = this.prepare_statement(sql)
    this.bind_all(stmt, params)
    var names: String[] = []
    let count = this.api.col_count.call([stmt])
    var c = 0
    while c < count {
      names.add(this.api.col_name.call([stmt, c]))
      c = c + 1
    }
    var rows = []
    var rc = this.api.step.call([stmt])
    while rc == 100 {
      rows.add(this.read_row(stmt, names))
      rc = this.api.step.call([stmt])
    }
    this.api.finalize.call([stmt])
    this.check(rc, "query failed")
    return rows
  }

  # First row or null.
  public sig query_one(sql: String, params: Any[] = []) {
    var rows = this.query(sql, params)
    if len(rows) == 0 { return null }
    return rows[0]
  }

  # First column of the first row or null.
  public sig scalar(sql: String, params: Any[] = []) {
    let stmt = this.prepare_statement(sql)
    this.bind_all(stmt, params)
    var value = null
    let rc = this.api.step.call([stmt])
    if rc == 100 {
      let t = this.api.col_type.call([stmt, 0])
      if t == 1 {
        value = this.api.col_int.call([stmt, 0])
      } else if t == 2 {
        value = this.api.col_double.call([stmt, 0])
      } else if t != 5 {
        value = this.api.col_text.call([stmt, 0])
      }
    }
    this.api.finalize.call([stmt])
    this.check(rc, "scalar failed")
    return value
  }

  public sig last_insert_id() -> Int {
    return this.api.last_rowid.call([this.db])
  }

  public sig begin() { this.exec("BEGIN") }
  public sig commit() { this.exec("COMMIT") }
  public sig rollback() { this.exec("ROLLBACK") }

  public sig table_exists(name: String) -> Bool {
    return this.scalar("select count(*) from sqlite_master where type='table' and name=?", [name]) > 0
  }

  public sig tables() {
    var names = []
    for row in this.query("select name from sqlite_master where type='table' order by name") {
      names.add(row["name"])
    }
    return names
  }

  public sig is_open() -> Bool { return this.opened }

  public sig close() -> Bool {
    if !this.opened { return false }
    this.api.close_v2.call([this.db])
    this.opened = false
    return true
  }
}

public sig open(path: String = ":memory:", read_only: Bool = false) -> Database {
  return new Database(path, read_only)
}

# Open, run `work(db)`, always close. Returns work's result.
public sig with_database(path: String, work) {
  var db = new Database(path)
  try {
    var result = work(db)
    db.close()
    return result
  } catch e {
    db.close()
    throw e
  }
}
