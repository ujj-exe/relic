<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/relic-white.svg">
    <img src="assets/relic-black.svg" alt="relic" height="64">
  </picture>
</p>

<p align="center">
  <b>Memory for AI agents.</b><br>
  Local, fast, and it stores everything without calling a model.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/licence-Apache--2.0-2f6fb3" alt="licence Apache-2.0">
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20Windows-000000" alt="platform macOS | Linux | Windows">
  <img src="https://img.shields.io/badge/built%20with-Rust-d4693a" alt="built with Rust">
  <img src="https://img.shields.io/badge/protocol-MCP-6b46c1" alt="protocol MCP">
</p>

---

Most AI memory systems spend a model call on everything they store: summarising, extracting, embedding, building graphs. relic stores without calling a model. It indexes raw history into structure (topics, entities, a timeline, values over time, statements that conflict) and gives the agent tools to navigate it: a map of what's known, search with dates, and SQL for counts and date arithmetic. Recall stays precise, predictable and cheap in tokens as memory grows, and conflicts are surfaced, not silently resolved.

- Works with Claude Code, Codex, Cursor and OpenCode over MCP.
- One local file. A 10-million-token history indexes in about a second.
- Search with dates, numbers tracked over time, and conflicting statements surfaced instead of silently resolved.
- Optional: meaning-based search with a local model, and fact extraction with the agent you already use.

## Benchmarks

![BEAM-10M overall scores](assets/beam10m.png)

**BEAM-10M** (200 questions, about 10M tokens per conversation). Answer model Claude Sonnet 5.5, judge gpt-4.1-mini (BEAM's official judge).

| | Official scorer | With [Supermemory's corrections](https://supermemory.ai/blog/beam-benchmark-bugs/) |
|---|---|---|
| relic | 63.7 | 67.4 |
| Supermemory | 68.0 | 70.5 |

Data: [`benchmarks/beam-10m`](benchmarks/beam-10m).

**BEAM-100K**, partial run (179 of 400 answered, 161 graded): 70.7 official, 74.0 with event ordering judged per item. Data: [`benchmarks/beam-100k`](benchmarks/beam-100k).

**SWE-ContextBench Lite**, retrieval only: how often the right past task is ranked first. Keyword search alone, no model.

| relic | LangMem | OpenViking | Mem0 | Supermemory |
|---|---|---|---|---|
| **53.5** | 55.6 | 38.4 | 25.3 | 23.2 |

Others from the [SWE-ContextBench paper](https://arxiv.org/abs/2602.08316), Table 5. Their memories held agent run logs; ours held each past issue and its merged fix. Data: [`benchmarks/swe-contextbench`](benchmarks/swe-contextbench).

**Cost per question** (Sonnet 5.5 list prices): relic's share $0.017 (BEAM-100K) to $0.024 (BEAM-10M), against about $0.037 for injecting 14K tokens of memory. Storing memory costs nothing.

Competitor numbers are as published; judges and answer models differ. The answer prompt is in [`benchmarks/answer-prompt.txt`](benchmarks/answer-prompt.txt) (it predates the rename and calls relic "m1").

## Install

```sh
brew install ujj-exe/relic/relic
```

Or `curl -fsSL https://github.com/ujj-exe/relic/releases/latest/download/install.sh | sh`. macOS (Apple Silicon, Intel) and Linux (x86_64, arm64).

Windows, in PowerShell:

```powershell
irm https://github.com/ujj-exe/relic/releases/latest/download/install.ps1 | iex
```

Then `relic setup claude --hooks` (or codex, cursor, opencode).

Agents: see [AGENTS.md](AGENTS.md).

## License

This repository (documentation, benchmark data, install script) is licensed under [Apache-2.0](LICENSE). The relic engine is closed source; its binaries are free to use under [these terms](BINARY-TERMS.md).