import sync
import thread

let hits = new sync.Atomic(0)
let log = new sync.Mutex([])
let jobs = new sync.Channel(8)
let results = new sync.Channel(0)
let wg = new sync.WaitGroup()
let gate = new sync.Barrier(3)
let rw = new sync.RwLock([0])
let once = new sync.Once()
let once_runs = new sync.Atomic(0)

sig bump(n: Int) -> Int {
  var i = 0
  while i < n {
    hits.increment()
    let j = i
    log.with((v) => { v.push(j) })
    i = i + 1
  }
  wg.done()
  return n
}

sig consumer(id: Int) -> Int {
  var done = 0
  jobs.for_each((j) => { results.send([id, j * j]); done = done + 1 })
  return done
}

sig rendezvous(id: Int) -> Int {
  gate.wait()
  rw.write((v) => { v[0] = v[0] + id })
  once.call(() => { once_runs.increment() })
  return rw.read((v) => v[0])
}

sig square(n: Int) -> Int { return n * n }

sig main() {
  wg.add(4)
  var hs = []
  for k in 0..4 { hs.push(thread.spawn("bump", [5000])) }
  wg.wait()
  for h in hs { thread.join(h) }
  println("atomic=" + str(hits.load()) + " (want 20000)")
  println("mutex-list len=" + str(log.read().length()) + " (want 20000)")

  var cs = []
  for k in 0..3 { cs.push(thread.spawn("consumer", [k])) }
  for j in 0..30 { jobs.send(j) }
  jobs.close()
  var total = 0
  for c in cs { total = total + thread.join(c) }
  results.close()
  var sum = 0
  results.for_each((r) => { sum = sum + r[1] })
  println("channel jobs=" + str(total) + " sumsq=" + str(sum) + " (want 30, 8555)")

  var rs = []
  for k in 1..4 { rs.push(thread.spawn("rendezvous", [k])) }
  for r in rs { thread.join(r) }
  println("rwlock=" + str(rw.read((v) => v[0])) + " once=" + str(once_runs.load()) + " (want 6, 1)")
  println(sync.parallel_map("square", [1, 2, 3, 4, 5, 6]))
}
main()
