# log

Leveled logger with optional file output.

```
import log
```

log - small leveled logger.

  import log
  var l = log.logger("app")                 # level INFO by default
  l.info("started")                         # [INFO] app: started
  l.debug("hidden")                         # below level, not printed
  l.level = log.DEBUG
  l.warn("careful " + str(3))
  log.info("module-level helper")
  var f = log.logger("svc", log.INFO, "/tmp/svc.log")   # also appends to a file

## Public API

- `public const DEBUG: Int`
- `public const INFO: Int`
- `public const WARN: Int`
- `public const ERROR: Int`
- `public const OFF: Int`
- `public class Logger`
- `public sig logger(name: String, level: Int = 20, path: String = "") -> Logger`
- `public sig debug(message: String) { logger("root", 10).debug(message) }`
- `public sig info(message: String) { logger("root").info(message) }`
- `public sig warn(message: String) { logger("root").warn(message) }`
- `public sig error(message: String) { logger("root").error(message) }`
