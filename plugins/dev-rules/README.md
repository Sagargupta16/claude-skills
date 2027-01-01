# Dev Rules Plugin

Development guardrails - git safety, security best practices, PR workflow discipline, and context optimization patterns.

## Skills

- **dev-rules**: Auto-activates as guardrails when writing code, making git operations, handling secrets, reviewing PRs, or working with dependencies. Enforces safe defaults without requiring manual invocation.

## Agents

| Agent | Model | Description |
|-------|-------|-------------|
| `guardrail-checker` | haiku | Verifies code changes follow git safety, security, and coding standards |

## Hooks

Registered in [`hooks/hooks.json`](hooks/hooks.json). All three match the `Bash` and the `PowerShell` tool. They split the command into its statements and words the way that shell does ([`hooks/lib/git-commands.sh`](hooks/lib/git-commands.sh)) and look only at those that run `git`, in the folder that a `cd` or `git -C` leads to. So a command that merely mentions `git commit` (a grep over the docs, or a commit message) is left alone.

| Hook | Event / matcher | Description |
|------|-----------------|-------------|
| `secret-guard` | PreToolUse / `Bash\|PowerShell`, on `git commit` | Blocks the commit (exit 2) when a secret pattern appears in what it would take in: the staged content, the files of a `git add` earlier in the same command, tracked changes with `-a` / `-am`, and files named in the commit. Lets placeholders such as `password = "${DB_PASSWORD}"` pass. Names each file and the pattern, never the value |
| `no-force-push` | PreToolUse / `Bash\|PowerShell`, on `git push` | Blocks (exit 2) a force push aimed at main, master, production, or release. Reads the refspec, so a target named on the command line counts, `HEAD` means the checked-out branch, `+branch` and `-fu` count as a force, and `--force` at a feature branch does not |
| `branch-guard` | PreToolUse / `Bash\|PowerShell`, on `git commit` | Warns when committing directly to main or master. Never blocks |

These hooks need `jq` on your PATH to read the tool call. Without it the two guards say so and stand down rather than blocking.

A hook runs before the command does, so `secret-guard` cannot see a file that the same command writes (`echo ... > config.py; git add config.py; git commit`). When a folder is only known once the command runs (`cd "$SOMEWHERE"`), or there is no repository to read yet, it says that the commit may not have been checked.

## What It Covers

| Area | Examples |
|------|---------|
| Git safety | No force push to main, no `reset --hard`, no `--no-verify` |
| Security | No committed secrets, parameterized queries, input validation |
| PR workflow | Read comments first, check merge readiness, verify before deleting forks |
| Context optimization | Progressive disclosure, targeted reads, efficient exploration |

## Example

When you run `git add .`, the skill intervenes:

```
WARN: `git add .` risks staging secrets or binaries.
Staging specific files instead: src/api.py, src/models.py
Skipped: .env (matches secret pattern)
```

## Installation

```
/plugin install dev-rules@sagar-dev-skills
```
