# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

import algorithm
import csv
import encoding
import json
import random
import range
import testing
import text
import uuid

var suite = new testing.TestSuite("Vyron pure standard library")
suite.equal(encoding.hex_encode([0, 15, 255]), "000fff", "hex encoding")
suite.equal(encoding.hex_decode("000fff"), [0, 15, 255], "hex decoding")
suite.equal(encoding.percent_decode(encoding.percent_encode("Vyron ✓ / std")), "Vyron ✓ / std", "UTF-8 percent round trip")
suite.equal(encoding.percent_decode("a+b"), "a+b", "RFC percent decode preserves plus")
suite.equal(encoding.form_decode("a+b"), "a b", "form decoding maps plus to space")
suite.equal(text.levenshtein("kitten", "sitting"), 3, "Levenshtein distance")
suite.equal(text.pad_left("7", 3, "0"), "007", "pad_left")
suite.equal(algorithm.lower_bound([1, 3, 3, 7], 3), 1, "lower bound")
suite.equal(algorithm.upper_bound([1, 3, 3, 7], 3), 3, "upper bound")
suite.equal(algorithm.insertion_sort([4, 1, 3]), [1, 3, 4], "generic insertion sort")
suite.equal(range.closed(3, 1, -1).to_array(), [3, 2, 1], "closed descending range")
suite.equal(range.of(1, 10, 2).length(), 5, "range length")

let quoted_empty = csv.parse("\"\"")
suite.equal(len(quoted_empty), 1, "CSV quoted empty field row count")
suite.equal(quoted_empty[0][0], "", "CSV quoted empty field value")
let csv_rows = csv.parse("name,note\r\nAda,\"compiler, VM\"")
suite.equal(csv_rows[1][1], "compiler, VM", "CSV quoted delimiter")

let document = json.parse("{\"name\":\"Vyron ✓\",\"ok\":true,\"values\":[1,null,2.5]}")
suite.equal(document["name"], "Vyron ✓", "JSON raw UTF-8")
suite.equal(json.parse(json.stringify(document))["ok"], true, "JSON parse/stringify")
suite.equal(json.parse("\"\\uD83D\\uDE80\""), "🚀", "JSON surrogate pair")

let first_random = random.seeded(1234).next_u32()
suite.equal(random.seeded(1234).next_u32(), first_random, "deterministic random seed")
suite.is_true(uuid.is_valid(uuid.v4()), "UUIDv4 formatting")

suite.report()
suite.assert_all()
