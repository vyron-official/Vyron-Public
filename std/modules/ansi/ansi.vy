package ansi

# Terminal colors and text styles.
#
#   import ansi
#   println(ansi.red("error"))
#   println(ansi.style().bold().green().on_black().paint("ok"))
#
# Color is off when output is not a terminal, NO_COLOR is set or TERM=dumb.
# FORCE_COLOR turns it on. set_enabled(...) overrides both.

import os
import io

var override_enabled: Int = -1

public sig set_enabled(value: Bool) {
    if value {
        override_enabled = 1
    } else {
        override_enabled = 0
    }
}

public sig enabled() -> Bool {
    if override_enabled >= 0 {
        return override_enabled == 1
    }
    if os.has_env("NO_COLOR") {
        return false
    }
    if os.has_env("FORCE_COLOR") {
        return true
    }
    if os.env("TERM") == "dumb" {
        return false
    }
    return io.stdout_is_terminal()
}

# Wraps text in an SGR code list such as "1;31". A reset inside the text
# (from a nested style) is followed by this style again.
public sig apply(codes: String, value: Any) -> String {
    var text = "" + value
    if codes == "" || !enabled() {
        return text
    }
    var open = "\x1b[" + codes + "m"
    return open + text.replace("\x1b[0m", "\x1b[0m" + open) + "\x1b[0m"
}

public class Style {
    var codes: String = ""

    public sig code(value: String) -> Style {
        var next = new Style()
        if this.codes == "" {
            next.codes = value
        } else {
            next.codes = this.codes + ";" + value
        }
        return next
    }

    public sig paint(value: Any) -> String {
        return apply(this.codes, value)
    }

    public sig bold() -> Style { return this.code("1") }
    public sig dim() -> Style { return this.code("2") }
    public sig italic() -> Style { return this.code("3") }
    public sig underline() -> Style { return this.code("4") }
    public sig blink() -> Style { return this.code("5") }
    public sig inverse() -> Style { return this.code("7") }
    public sig hidden() -> Style { return this.code("8") }
    public sig strikethrough() -> Style { return this.code("9") }
    public sig black() -> Style { return this.code("30") }
    public sig bright_black() -> Style { return this.code("90") }
    public sig on_black() -> Style { return this.code("40") }
    public sig on_bright_black() -> Style { return this.code("100") }
    public sig red() -> Style { return this.code("31") }
    public sig bright_red() -> Style { return this.code("91") }
    public sig on_red() -> Style { return this.code("41") }
    public sig on_bright_red() -> Style { return this.code("101") }
    public sig green() -> Style { return this.code("32") }
    public sig bright_green() -> Style { return this.code("92") }
    public sig on_green() -> Style { return this.code("42") }
    public sig on_bright_green() -> Style { return this.code("102") }
    public sig yellow() -> Style { return this.code("33") }
    public sig bright_yellow() -> Style { return this.code("93") }
    public sig on_yellow() -> Style { return this.code("43") }
    public sig on_bright_yellow() -> Style { return this.code("103") }
    public sig blue() -> Style { return this.code("34") }
    public sig bright_blue() -> Style { return this.code("94") }
    public sig on_blue() -> Style { return this.code("44") }
    public sig on_bright_blue() -> Style { return this.code("104") }
    public sig magenta() -> Style { return this.code("35") }
    public sig bright_magenta() -> Style { return this.code("95") }
    public sig on_magenta() -> Style { return this.code("45") }
    public sig on_bright_magenta() -> Style { return this.code("105") }
    public sig cyan() -> Style { return this.code("36") }
    public sig bright_cyan() -> Style { return this.code("96") }
    public sig on_cyan() -> Style { return this.code("46") }
    public sig on_bright_cyan() -> Style { return this.code("106") }
    public sig white() -> Style { return this.code("37") }
    public sig bright_white() -> Style { return this.code("97") }
    public sig on_white() -> Style { return this.code("47") }
    public sig on_bright_white() -> Style { return this.code("107") }
    public sig gray() -> Style { return this.code("90") }

    public sig color(n: Int) -> Style { return this.code("38;5;" + clamp(n)) }
    public sig background(n: Int) -> Style { return this.code("48;5;" + clamp(n)) }
    public sig rgb(r: Int, g: Int, b: Int) -> Style {
        return this.code("38;2;" + clamp(r) + ";" + clamp(g) + ";" + clamp(b))
    }
    public sig on_rgb(r: Int, g: Int, b: Int) -> Style {
        return this.code("48;2;" + clamp(r) + ";" + clamp(g) + ";" + clamp(b))
    }
}

sig clamp(n: Int) -> Int {
    if n < 0 {
        return 0
    }
    if n > 255 {
        return 255
    }
    return n
}

public sig style() -> Style {
    return new Style()
}

public sig bold(value: Any) -> String { return apply("1", value) }
public sig dim(value: Any) -> String { return apply("2", value) }
public sig italic(value: Any) -> String { return apply("3", value) }
public sig underline(value: Any) -> String { return apply("4", value) }
public sig blink(value: Any) -> String { return apply("5", value) }
public sig inverse(value: Any) -> String { return apply("7", value) }
public sig hidden(value: Any) -> String { return apply("8", value) }
public sig strikethrough(value: Any) -> String { return apply("9", value) }
public sig black(value: Any) -> String { return apply("30", value) }
public sig bright_black(value: Any) -> String { return apply("90", value) }
public sig on_black(value: Any) -> String { return apply("40", value) }
public sig on_bright_black(value: Any) -> String { return apply("100", value) }
public sig red(value: Any) -> String { return apply("31", value) }
public sig bright_red(value: Any) -> String { return apply("91", value) }
public sig on_red(value: Any) -> String { return apply("41", value) }
public sig on_bright_red(value: Any) -> String { return apply("101", value) }
public sig green(value: Any) -> String { return apply("32", value) }
public sig bright_green(value: Any) -> String { return apply("92", value) }
public sig on_green(value: Any) -> String { return apply("42", value) }
public sig on_bright_green(value: Any) -> String { return apply("102", value) }
public sig yellow(value: Any) -> String { return apply("33", value) }
public sig bright_yellow(value: Any) -> String { return apply("93", value) }
public sig on_yellow(value: Any) -> String { return apply("43", value) }
public sig on_bright_yellow(value: Any) -> String { return apply("103", value) }
public sig blue(value: Any) -> String { return apply("34", value) }
public sig bright_blue(value: Any) -> String { return apply("94", value) }
public sig on_blue(value: Any) -> String { return apply("44", value) }
public sig on_bright_blue(value: Any) -> String { return apply("104", value) }
public sig magenta(value: Any) -> String { return apply("35", value) }
public sig bright_magenta(value: Any) -> String { return apply("95", value) }
public sig on_magenta(value: Any) -> String { return apply("45", value) }
public sig on_bright_magenta(value: Any) -> String { return apply("105", value) }
public sig cyan(value: Any) -> String { return apply("36", value) }
public sig bright_cyan(value: Any) -> String { return apply("96", value) }
public sig on_cyan(value: Any) -> String { return apply("46", value) }
public sig on_bright_cyan(value: Any) -> String { return apply("106", value) }
public sig white(value: Any) -> String { return apply("37", value) }
public sig bright_white(value: Any) -> String { return apply("97", value) }
public sig on_white(value: Any) -> String { return apply("47", value) }
public sig on_bright_white(value: Any) -> String { return apply("107", value) }
public sig gray(value: Any) -> String { return apply("90", value) }
public sig rgb(r: Int, g: Int, b: Int, value: Any) -> String {
    return style().rgb(r, g, b).paint(value)
}
