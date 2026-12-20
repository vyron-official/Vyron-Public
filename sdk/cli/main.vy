package cli

import args

public class Cli {
  private var name: String = "app"
  private var commands = {}

  init(name: String) { this.name = name }

  # handler receives the parsed result of args.parse and returns an exit code.
  public sig command(name: String, handler) -> Void { this.commands[name] = handler }

  public sig run(argv) -> Int {
    let parsed = args.parse(argv)
    let positional = parsed["positional"]
    if len(positional) == 0 || !this.commands.has(positional[0]) {
      println("usage: " + this.name + " <command> [options]")
      for key in this.commands.keys() { println("  " + key) }
      return 2
    }
    let handler = this.commands[positional[0]]
    return handler(parsed)
  }
}
