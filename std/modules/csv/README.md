# csv

CSV parse/format/load/save, header-aware records.

```
import csv
```

csv - RFC 4180 CSV reading and writing.

  import csv
  let rows = csv.parse("a,b\n1,\"x,y\"\n")          # [[a,b],[1,"x,y"]]
  let recs = csv.records("name,age\nann,5\n")       # [{name: ann, age: 5}]  (header row -> keys)
  println(csv.format([["a", "b c"], [1, "q\"t"]]))
  let table = csv.load("data.csv")
  csv.save("out.csv", table)

Fields stay Strings (convert with int()/float()); `records` converts numbers.

## Public API

- `public sig parse(text: String, delimiter: String = ",")`
- `public sig records(text: String, delimiter: String = ",")`
- `public sig format(rows, delimiter: String = ",") -> String`
- `public sig format_records(recs, delimiter: String = ",") -> String`
- `public sig load(path: String, delimiter: String = ",")`
- `public sig save(path: String, rows, delimiter: String = ",") -> Bool`
