---
status: accepted
date: 2026-12-14
---

# Only a terminal session falls back off ai-proxy; programs stay on it and fail there

## Context and Problem Statement

The `claude` and `codex` wrappers asked `ai-proxy ready` before each start and,
when the proxy did not answer, started on the profile's own login instead. For
a person at a shell that is the point: the CLI keeps working while asgard is
down. A program driving the CLI, such as T3 Code through the Agent SDK or
`codex app-server`, starts one long-lived process per thread, so a single
blip pinned that thread to an account login for its whole life, spending the
account's own limits with nothing to say so.

## Considered Options

1. Decide by whether stdin is a terminal: a terminal may fall back; anything
   else is sent to the proxy without probing it.
2. Mark known programs (an environment variable set in T3 Code's service).
3. Outside a terminal, refuse to start when the proxy is not ready.

## Decision Outcome

Chosen: option 1, as `ai-proxy use`, which both wrappers run in place of
`ready`. In a terminal it is `ready`. Otherwise it succeeds without a probe
(for claude it prints the pool host's settings), so the session talks to the
proxy and its requests fail there while the proxy is down, logged out
included. A broken route config still exits 2 either way.

- Option 2 rejected: it protects only the programs someone remembered to
  mark, and anything new (a script, an editor plugin, cron) would fall back
  silently, which is the failure being fixed.
- Option 3 rejected: programs also run commands that never reach a model
  (`codex mcp list`, `app-server --help`, `claude --version`), and refusing
  those breaks T3 Code's capability probes while the proxy is down.

### Consequences

- Good: no program can end up on an account login by accident, whatever
  launches it.
- Good: non-terminal starts skip the probe, so they start faster.
- Bad: a person piping into the CLI (`echo hi | claude -p`) counts as a
  program and gets no fallback; `claude -p hi` from a shell still does.
- Bad: a program that gives the CLI a pty counts as a person.
