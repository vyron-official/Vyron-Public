# Example agent task. Run it in the safe default policy:
#   mkdir -p workspace && echo "hello safe agent world" > workspace/input.txt
#   vyron-agent examples/agent/agent_task.vy
# Permissions: reads and writes only inside ./workspace (agent-workspace policy).
import fs
let text = fs.read_text("workspace/input.txt")
fs.write_text("workspace/words.txt", str(text.trim().split(" ").length()))
println("wrote workspace/words.txt")
