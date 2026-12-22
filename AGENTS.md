# relic: instructions for AI agents

relic is a local memory for AI agents, exposed over MCP. Use this file to install it for a user or to work with it.

## Install

```sh
brew install ujj-exe/relic/relic                                                   # macOS, Linux
curl -fsSL https://github.com/ujj-exe/relic/releases/latest/download/install.sh | sh  # or this
irm https://github.com/ujj-exe/relic/releases/latest/download/install.ps1 | iex      # Windows, in PowerShell
```

Then connect it to the agent the user runs (backs up config files first; `--dry-run` previews):

```sh
relic setup claude --hooks   # Claude Code; also: codex, cursor, opencode, print (JSON for any MCP client)
```

`--hooks` records every prompt and reply into memory as the session goes. Without it, memory holds only what agents store.

## Where memory lives

- Inside a git repository: `<repo>/.relic/memory.db` (one memory per project).
- Elsewhere: `~/.local/share/relic/memory.db`. `relic setup <agent> --global` uses one memory everywhere.

## Using the memory tools

- Start with `read("/map")`: every topic and entity, before searching.
- `search` returns facts and events first, then raw turns, each with date, session and who said it. Add `from`/`to`
  to limit dates, or `all: true` to get every match in date order.
- `read("/turn/<id>")` shows a hit in context. `read("/values/<topic>")` lists numbers the user stated, oldest first.
- Use `sql` for counts, totals and date arithmetic: `SELECT julianday('2025-02-01') - julianday('2025-01-21')`.
- When the user has said conflicting things, say so, quote both with dates, and ask which is right.
- Cite the ids you used. Before answering that something isn't in memory, search with other wordings.

## Embeddings (meaning-based search)

The model ships with relic. It is on by default on Apple Silicon and off elsewhere (a CPU is too slow).

```sh
relic embed --status   # on or off, and why
relic embed --on       # or --off
```

## Privacy

Everything stays on the machine. No model runs when memory is stored unless the user opts in to fact extraction
(`relic setup <agent> --extract claude|codex`, which uses their own agent's account).