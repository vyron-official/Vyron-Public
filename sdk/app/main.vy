package app

# Minimal lifecycle: start hooks, main body, stop hooks (reverse order, always run).
public class App {
  private var starts = []
  private var stops = []

  public sig on_start(hook) -> Void { this.starts.add(hook) }
  public sig on_stop(hook) -> Void { this.stops.add(hook) }

  public sig run(body) -> Any {
    try {
      for hook in this.starts { hook() }
      return body()
    } finally {
      var i = len(this.stops) - 1
      while i >= 0 {
        let hook = this.stops[i]
        hook()
        i = i - 1
      }
    }
  }
}
