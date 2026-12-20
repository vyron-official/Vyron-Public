# ansi

```vyron
import ansi

println(ansi.red("error"))
println(ansi.style().bold().bright_green().paint("done"))
println(ansi.rgb(255, 136, 0, "orange"))
```

Colors: black, red, green, yellow, blue, magenta, cyan, white, gray, each with
`bright_`, `on_` and `on_bright_` forms (except gray). Styles: bold, dim, italic,
underline, blink, inverse, hidden, strikethrough. `style().color(n)` and
`.background(n)` use the 256-color palette; `.rgb` and `.on_rgb` use truecolor.

Color is off when output is piped, `NO_COLOR` is set or `TERM=dumb`.
`FORCE_COLOR` turns it on; `set_enabled(Bool)` overrides everything.
