# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

import json

# Regression: nested mutable values parsed from a loop that also invokes
# instance methods must preserve JsonReader field updates under default JIT.
let parsed = json.parse("{\"name\":\"Vyron\",\"ok\":true,\"values\":[1,null,2.5]}")
println(parsed["name"])
println(parsed["ok"])
println(len(parsed["values"]))
println(json.stringify(parsed))
