# CLAUDE.md

> Stacks on the workspace root `CLAUDE.md`, which loads by itself. Only what the code does not show.

A public Claude Code plugin marketplace (`sagar-dev-skills`): plugins of skills, commands, agents and hooks in `plugins/`, plus entries that point at other repos of Sagar's. Markdown, JSON and shell, no build.

## Run and check

```
bash scripts/validate-plugins.sh
bash scripts/check-links.sh
bash tests/hooks/run.sh      # --ref <tag> replays it against an older release's hooks
bash scripts/demo.sh --json | diff -u docs/demo/hooks-demo.json -
```

CI (`validate.yml`) runs these and skillcheck. After changing a hook's messages, regenerate the demo transcript and SVGs as `docs/demo/README.md` says. `docs/readme/*.svg` are drawn by `python scripts/build_pictures.py` from `marketplace.json`, the plugin folders and that transcript: run it after changing a plugin's parts or the list, never edit the SVGs.

## Not visible in the code

- `release.yml` runs after validation passes on `main`: when `v<metadata.version>` in `marketplace.json` has no release yet, it tags and publishes one with that version's CHANGELOG section. Bumping `metadata.version` is what releases.
- A local plugin's `source` is the full path `./plugins/{name}`, and there is no `metadata.pluginRoot`: Claude Code ignores it for such a path, and with it Copilot CLI installs none of the 16 plugins.
- Entries with `{"source": "github"}` are validated in their own repos; here only the entry's shape is checked. Their `version` is written by hand in `marketplace.json` and is only a label: no entry is pinned with `ref` or `sha`, so an install takes what that repo's `main` has.
- Nothing checks that a plugin's `.claude-plugin/plugin.json` version matches its `marketplace.json` entry; change both.
- `configs/settings.template.json` enables every plugin and `configs/recommended-plugins.md` tiers them: update them, and the README tables and install commands, when a plugin is added or removed.

## Gotchas

- A hook runs only when `hooks/hooks.json` registers it (events nested under a `hooks` key); scripts are never discovered by themselves.
- A hook gets the tool call as JSON on stdin, not as arguments, and a `Bash` matcher fires on every Bash call, so gate on the event, the tool and then the command. Match `Bash|PowerShell`: `Bash` alone misses every command of the PowerShell tool.
- The `dev-rules` hooks read a command through `hooks/lib/git-commands.sh`. `agent-brain` ships a copy of it and of `secret-guard.sh`: change both repos.
- Exit 0 is no decision, exit 2 blocks with stderr as the reason, any other code is a non-blocking error. Exit-0 stdout reaches only the debug log, so a warn-only hook prints a `systemMessage` JSON object.
- Hook scripts start with `#!/usr/bin/env bash` and `set -euo pipefail`. Fake secrets in the hook tests are built from split strings so no file holds a literal token.
- The command frontmatter field is `user-invocable`; `user_invocable` is not read and the validator rejects it.

## Rules here

- Plugins are for any user: no hardcoded usernames or paths, language-agnostic where possible.
- Skill descriptions start with "Use when". SKILL.md stays under 500 lines, with the rest in `references/`; Quick Reference and Anti-Patterns tables follow `CONTRIBUTING.md`.
- Agents here use `sonnet` for reasoning and `haiku` for mechanical work. This marketplace's exception to the global model rule: no agent uses `opus`.
- One plugin per contributed PR.