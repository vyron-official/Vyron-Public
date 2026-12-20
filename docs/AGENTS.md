# Vyron for AI agents

Let an AI agent write code, then run it where it can only touch what you allow.

## One-command setup

```sh
curl -fsSL https://raw.githubusercontent.com/vyron-official/Vyron-Public/main/packaging/agent-setup.sh | sh
```

This installs Vyron (if missing), the `vyron-agent` runner and four ready-made policies.

## Run code

```sh
vyron-agent -c 'println(6 * 7)'                  # a snippet from the agent
vyron-agent task.vy                              # a file
vyron-agent --policy readonly --time 10 task.vy  # pick a policy and limits
vyron-agent --explain task.vy                    # show what it could touch
vyron-agent --json --audit runs.log -c '...'     # for agent frameworks
```

## Ready-made policies

| Name | Code can... |
|---|---|
| `strict` | compute only: no files, network, environment or processes |
| `readonly` | read files in `./workspace` |
| `workspace` (default) | read and write files in `./workspace` |
| `web` | workspace plus HTTPS to hosts you list; local services and cloud metadata are always blocked |

All policies also block environment variables (so API keys stay safe), starting
processes, and native code. Limits default to 30 seconds and 512 MiB.
Edit `~/.local/share/vyron/policies/agent-*.vyp` or pass your own `.vyp` file.

## JSON result for your agent framework

```
{"ok":true,"exit":0,"policy":"workspace","duration_s":0,"stdout":"42\n","stderr":""}
```

A denied action ends the run with a clear message in `stderr`, for example
`permission denied: fs.write ... is not granted in sandbox mode`, so the agent
can read it and correct itself.

## Audit trail

`--audit runs.log` appends one JSON line per run: time, policy, SHA-256 of the
code, exit code and duration.

## Licensing

Running agent-written code inside a business or product is Commercial Use; see
`docs/LICENSING.md`.
