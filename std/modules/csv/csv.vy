# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package csv

# csv - RFC 4180 CSV reading and writing.
#
#   import csv
#   let rows = csv.parse("a,b\n1,\"x,y\"\n")          # [[a,b],[1,"x,y"]]
#   let recs = csv.records("name,age\nann,5\n")       # [{name: ann, age: 5}]  (header row -> keys)
#   println(csv.format([["a", "b c"], [1, "q\"t"]]))
#   let table = csv.load("data.csv")
#   csv.save("out.csv", table)
#
# Fields stay Strings (convert with int()/float()); `records` converts numbers.

import file

public sig parse(text: String, delimiter: String = ",") {
  var rows = []
  var row = []
  var field = ""
  var quoted = false
  var any = false
  var i = 0
  let n = len(text)
  while i < n {
    let ch = text[i]
    var code = 256
    if type_name(ch) == "char" { code = int(ch) }
    if quoted {
      if code == 34 {
        if i + 1 < n && text[i + 1] == '"' {
          field = field + "\""
          i = i + 1
        } else {
          quoted = false
        }
      } else {
        field = field + ch
      }
    } else if code == 34 {
      quoted = true
      any = true
    } else if str(ch) == delimiter {
      row.add(field)
      field = ""
      any = true
    } else if code == 13 {
      # skip, handled with \n
    } else if code == 10 {
      row.add(field)
      rows.add(row)
      row = []
      field = ""
      any = false
    } else {
      field = field + ch
      any = true
    }
    i = i + 1
  }
  if any || field != "" {
    row.add(field)
    rows.add(row)
  }
  return rows
}

sig convert(value: String) {
  if value == "" { return value }
  let t = value.trim()
  try {
    return int(t)
  } catch _ {
  }
  try {
    return float(t)
  } catch _ {
  }
  return value
}

# First row = column names; later rows become Dicts. Numeric text turns into numbers.
public sig records(text: String, delimiter: String = ",") {
  let rows = parse(text, delimiter)
  if len(rows) == 0 { return [] }
  let names = rows[0]
  var out = []
  var r = 1
  while r < len(rows) {
    var rec = {}
    var c = 0
    while c < len(names) {
      if c < len(rows[r]) { rec[names[c]] = convert(rows[r][c]) } else { rec[names[c]] = "" }
      c = c + 1
    }
    out.add(rec)
    r = r + 1
  }
  return out
}

sig cell(value, delimiter: String) -> String {
  var s = ""
  if value != null { s = str(value) }
  if s.contains(delimiter) || s.contains("\"") || s.contains("\n") || s.contains("\r") {
    return "\"" + s.replace("\"", "\"\"") + "\""
  }
  return s
}

public sig format(rows, delimiter: String = ",") -> String {
  var lines = []
  for row in rows {
    var cells = []
    for v in row { cells.add(cell(v, delimiter)) }
    lines.add(delimiter.join(cells))
  }
  return "\n".join(lines) + "\n"
}

# Dicts -> CSV using the first record's keys as the header.
public sig format_records(recs, delimiter: String = ",") -> String {
  if len(recs) == 0 { return "" }
  let keys = recs[0].keys()
  var rows = [keys]
  for rec in recs {
    var r = []
    for k in keys { r.add(rec.get(k, "")) }
    rows.add(r)
  }
  return format(rows, delimiter)
}

public sig load(path: String, delimiter: String = ",") {
  return parse(file.open(path).readText(), delimiter)
}

public sig save(path: String, rows, delimiter: String = ",") -> Bool {
  file.open(path).writeText(format(rows, delimiter))
  return true
}
