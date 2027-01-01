# Claude Skills

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Plugins](https://img.shields.io/badge/plugins-16_%2B_6_external-green.svg)](#plugins)
[![Version](https://img.shields.io/badge/version-5.12.2-orange.svg)](CHANGELOG.md)
[![CI](https://github.com/Sagargupta16/claude-skills/actions/workflows/validate.yml/badge.svg)](https://github.com/Sagargupta16/claude-skills/actions)

A plugin marketplace for Claude Code. Install only the plugins you want: hooks that stop a leaked key, commands for commits and pull requests, dependency and repo audits, refactoring, Docker, diagrams, video and more.

<p>
<picture>
  <source media="(max-width: 1011px) and (prefers-color-scheme: dark)" srcset="docs/readme/install-dark-phone.svg">
  <source media="(max-width: 1011px)" srcset="docs/readme/install-light-phone.svg">
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/install-dark.svg">
  <img src="docs/readme/install-light.svg" width="880" alt="Left, a terminal: claude plugin install dev-rules --marketplace Sagargupta16/claude-skills adds the marketplace and installs one plugin. It brought 3 hooks (secret-guard, no-force-push, branch-guard), 1 agent (guardrail-checker) and 1 skill (dev-rules). Right, Claude Code: asked to commit the api client, it runs git commit, and the secret-guard hook answers first: BLOCKED: Potential secrets detected in the content this commit would include, client.py. Remove secrets from these files before committing.">
</picture>
</p>

```bash
claude plugin install dev-rules --marketplace Sagargupta16/claude-skills
```

Then start a new session. From now on, in the commands Claude runs with its Bash or PowerShell tool, `dev-rules` blocks a `git push --force` to `main` and a `git commit` that would take in an API key in a format it knows, and warns about a commit made directly on `main`. It reads what is staged and what the command itself adds: the files of a `git add` in front of the commit, of `commit -a`, and those the commit names. A file that the same command writes is not seen, because a hook runs before the command does. Its hooks need `jq` on your PATH.

**[How it works](#how-it-works)** | **[Find your plugin](#plugins)** | **[Install](#installation)** | **[Other agents](#other-agents)** | **[The hooks, tested](#tested-guardrail-hooks)**

---

## How It Works

<p>
<picture>
  <source media="(max-width: 1011px) and (prefers-color-scheme: dark)" srcset="docs/readme/how-it-works-dark-phone.svg">
  <source media="(max-width: 1011px)" srcset="docs/readme/how-it-works-light-phone.svg">
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/how-it-works-dark.svg">
  <img src="docs/readme/how-it-works-light.svg" width="880" alt="One marketplace, added once, lists 22 plugins, 6 of them in repos of their own. Three are picked: dev-workflow, dev-rules and debug-triage. In the session each of their parts has its moment. You paste a stack trace: the debug-triage skill loads. You type /dev-workflow:commit: the command runs. You ask to review the changes you made: the code-reviewer agent gets the job. Claude tries a force push to main: the no-force-push hook blocks it.">
</picture>
</p>

1. **Add the marketplace once.** Claude Code reads [`marketplace.json`](.claude-plugin/marketplace.json), the list of plugins. Nothing from the list runs yet.
2. **Pick single plugins.** A plugin is a folder in [`plugins/`](plugins), or a repo of its own. What you do not install adds nothing to your sessions.
3. **Each part has its moment.** A skill loads when your request fits its description. A command runs when you type it. An agent takes one job and reports back. A hook runs on the tool calls it watches. None of the plugins brings an MCP server.
4. **Only hooks can say no.** `secret-guard` and `no-force-push` stop the call. The other hooks in this repo warn or format.

<details>
<summary><b>The whole chain, file by file</b></summary>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/diagrams/how-it-works-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/diagrams/how-it-works-light.svg">
  <img width="880" src="docs/diagrams/how-it-works-light.svg" alt="How the marketplace works: when you run /plugin marketplace add, Claude Code reads .claude-plugin/marketplace.json from Sagargupta16/claude-skills on GitHub. Each entry names a source: ./plugins/&lt;name&gt; for the 16 plugins in this repo, or a github source for the external plugin repos svg-forge, orrery, foreman, zoetrope, farrier and tidemark. /plugin install fetches the plugin from that source into your Claude Code session, which loads its skills (the description always, the body on demand), its slash commands such as /commit and /review, its agents as isolated sub-conversations, and its hooks/hooks.json, which registers PreToolUse and PostToolUse hooks. On a matching tool call Claude Code runs the hook's bash script with the tool call as JSON on stdin. The script blocks the call with exit 2 and a reason on stderr (secret-guard, no-force-push), shows a warning with exit 0 and a systemMessage (the four warn-only hooks), or lets it through silently with exit 0.">
</picture>

The spec behind the picture is [`docs/diagrams/how-it-works.yaml`](docs/diagrams/how-it-works.yaml), rendered with [orrery](https://github.com/Sagargupta16/orrery).

- **Content only, no runtime.** What you install from this repo is Markdown, JSON and bash. Claude Code is the runtime; this repo only ships what it loads.
- **Progressive disclosure.** A skill's `description` is the only part always in context, so each one starts with `Use when ...` to say exactly when it should fire. Long rule sets (`clean-code`, `motion`) live in `references/` and load only when the skill needs them.
- **Hooks follow Claude Code's contract, not a guess at it.** Each script is registered in `hooks/hooks.json`, reads the tool call as JSON on stdin and warns through a `systemMessage` JSON object. The five shell hooks match `Bash|PowerShell`, gate on `hook_event_name` and `tool_name` and split the command on shell separators so `grep "git commit"` does not trigger them, and the two that stop a call (`secret-guard`, `no-force-push`) block with `exit 2`. `auto-format` runs on `Write|Edit` and never blocks. 5.3.0 is the release where all six hooks were found inert and rewired; the [CHANGELOG](CHANGELOG.md) has the full story.
- **External plugins stay in their own repo.** `svg-forge`, for example, is listed with a `github` source, so it is versioned, tested and released on its own while installing from this marketplace.
- **CI guards the format.** Every pull request and every push to `main` runs [`scripts/validate-plugins.sh`](scripts/validate-plugins.sh) (manifests, frontmatter, hook registration against the real event list), [skillcheck](https://github.com/Sagargupta16/skillcheck) (Agent Skills spec lint), [`scripts/check-links.sh`](scripts/check-links.sh) (relative links across every tracked Markdown file), the [hook test suite](tests/hooks/run.sh) and a diff of the demo transcript against what the hooks print today.
- **Each new version becomes a release.** When `Validate Plugins` passes on `main`, the [Release workflow](.github/workflows/release.yml) reads `metadata.version` from `marketplace.json` and, if `v<version>` does not exist yet, tags that commit and publishes a GitHub Release whose notes are that version's CHANGELOG section ([`scripts/release-notes.sh`](scripts/release-notes.sh)).

Run the same gates locally:

```bash
bash scripts/validate-plugins.sh
bash scripts/check-links.sh
bash tests/hooks/run.sh
bash scripts/demo.sh --json | diff -u docs/demo/hooks-demo.json -
```

</details>

---

## Plugins

Find what you want to do, and put that name in the install command. A name with a star lives in a repo of its own and installs the same way.

| You want to | Plugin | It starts when |
|---|---|---|
| Stop a leaked key or a force push to `main` | [**dev-rules**](plugins/dev-rules) | Claude runs `git commit` or `git push` |
| Commit, test, review and open pull requests by command | [**dev-workflow**](plugins/dev-workflow) | you type `/dev-workflow:commit`, `:test`, `:review`, `:pr`; its format hook runs after Claude writes a file |
| Get the cause, the fix and a test for an error | [**debug-triage**](plugins/debug-triage) | you paste the error |
| Know what a pull request does before you read it | [**diff-explain**](plugins/diff-explain) | you ask what it does |
| Get through a rebase or a merge conflict | [**git-advanced**](plugins/git-advanced) | you ask, or type `/git-advanced:resolve-conflict`; its message check runs after `git commit` |
| Restructure code without changing what it does | [**refactoring**](plugins/refactoring) | you ask, or type `/refactoring:refactor` |
| Write cleaner Python | [**clean-code**](plugins/clean-code) | Claude writes or reviews Python |
| Put an app in a container | [**docker-deploy**](plugins/docker-deploy) | you ask, or type `/docker-deploy:dockerize` |
| Start a FastAPI, React and MongoDB app | [**farm-stack**](plugins/farm-stack) | you ask, or type `/farm-stack:scaffold-farm` |
| Add, check or fix animation on a page | [**motion**](plugins/motion) | you ask, or type `/motion:motion audit` |
| Find vulnerable, outdated or unused dependencies | [**deps-audit**](plugins/deps-audit) | you ask, or type `/deps-audit:audit-deps` |
| Sort a pile of Renovate pull requests | [**renovate-triage**](plugins/renovate-triage) | you type `/renovate-triage`, only then |
| Contribute to a repo that is not yours | [**oss-contrib**](plugins/oss-contrib) | you ask, or type `/oss-contrib:sync-upstream`, `:prep-pr`; its sync check runs before `gh pr create` |
| Get a repo ready to be public | [**repo-polish**](plugins/repo-polish) | you ask, or type `/repo-polish:polish-repo` |
| Know when to compact, clear or rewind | [**context-management**](plugins/context-management) | you ask, or type `/context-management:manage-context` |
| Save what you told Claude in this session | [**starter-session-audit**](plugins/starter-session-audit) | you type `/starter-session-audit`, only then |
| Repair an aged `CLAUDE.md`, rules and skills | [**farrier**](https://github.com/Sagargupta16/farrier) \* | you ask, or type `/farrier:fix` |
| See how far each ask is and how long it still takes | [**tidemark**](https://github.com/Sagargupta16/tidemark) \* | you ask for anything |
| Split a big task over several agents | [**foreman**](https://github.com/Sagargupta16/foreman) \* | you ask, or type `/foreman:dispatch` |
| Draw architecture and flow diagrams | [**orrery**](https://github.com/Sagargupta16/orrery) \* | you ask, or type `/orrery:draw` |
| Make animated README cards, loaders and banners | [**svg-forge**](https://github.com/Sagargupta16/svg-forge) \* | you ask, or type `/svg-forge:animated-svg` |
| Make a short video from code | [**zoetrope**](https://github.com/Sagargupta16/zoetrope) \* | you ask, or type `/zoetrope:zoetrope` |

The short names work too, `/commit` for `/dev-workflow:commit`, [unless another command already has that name](https://code.claude.com/docs/en/skills). Claude Code has its own `/review`, `/status` and `/motion`, so type those three in full.

### Where to Start

- **`dev-rules`** -- the [tested hooks](#tested-guardrail-hooks), plus a guardrail skill for git safety, secrets, PR workflow and dependencies.
- **`starter-session-audit`** -- at the end of a session, scans the conversation for corrections, preferences and decisions you never saved, and proposes where to save each.
- **`renovate-triage`** -- sorts every open Renovate PR across your repos into merge, close or defer.
- **`svg-forge`** (external) -- animated README cards and diagrams that survive GitHub's image proxy. The [hook demo](#tested-guardrail-hooks) was made with it.

### What Each One Brings

<details>
<summary><b>Development essentials</b>: dev-workflow, dev-rules, refactoring, git-advanced, diff-explain, debug-triage, clean-code</summary>

| Plugin | Commands | Agents | Hooks | What It Does |
|--------|----------|--------|-------|-------------|
| **dev-workflow** | `/commit`, `/review`, `/test`, `/fix`, `/pr`, `/status`, `/check-pr` | code-reviewer, debugger | auto-format | Everyday dev commands. They use `!` dynamic context injection, so each one starts with the live state of your repo. |
| **dev-rules** | _(skill, loads by itself)_ | guardrail-checker | secret-guard, no-force-push, branch-guard | Guardrails: git safety, security, PR workflow, context optimization, CLAUDE.md authoring |
| **refactoring** | `/refactor` | refactorer | - | Code smell detection, extract/rename/move, migration patterns (JS->TS, CJS->ESM) |
| **git-advanced** | `/resolve-conflict` | git-assistant | commit-lint | Rebase, cherry-pick, bisect, stash, conflict resolution, undo |
| **diff-explain** | _(skill only)_ | - | - | One-paragraph plain-English summary of a diff. Groups by concern, flags risks. |
| **debug-triage** | _(skill only)_ | - | - | Cause-fix-test triage from a pasted stack trace. No lectures. |
| **clean-code** | _(skill only)_ | - | - | Boy Scout Rule + Robert Martin's full Clean Code catalog for Python. Violations flagged by rule ID. |

</details>

<details>
<summary><b>Your stack</b>: farm-stack, docker-deploy, motion</summary>

| Plugin | Commands | Agents | Hooks | What It Does |
|--------|----------|--------|-------|-------------|
| **farm-stack** | `/scaffold-farm` | farm-scaffolder | - | FastAPI + React + MongoDB patterns, project scaffolding, config, Docker |
| **docker-deploy** | `/dockerize` | dockerfile-optimizer | - | Multi-stage Dockerfiles, compose patterns, image optimization, security |
| **motion** | `/motion:motion audit\|add\|fix` _(the skill, by name)_ | - | - | Animation in three modes: 12-principles audit, add micro-interactions, fix jank |

</details>

<details>
<summary><b>Dependencies, open source and repo upkeep</b>: deps-audit, renovate-triage, oss-contrib, repo-polish</summary>

| Plugin | Commands | Agents | Hooks | What It Does |
|--------|----------|--------|-------|-------------|
| **deps-audit** | `/audit-deps` | dependency-auditor | - | Vulnerability scanning, outdated packages, unused deps, update strategies |
| **renovate-triage** | `/renovate-triage` _(skill, only when typed)_ | - | - | Batch-triage open Renovate PRs across all your repos into merge / close / defer. Needs `gh`. |
| **oss-contrib** | `/sync-upstream`, `/prep-pr` | pr-analyzer | upstream-sync-check | Fork sync, upstream compliance, CLA/DCO signing, AI disclosure, PR quality bar |
| **repo-polish** | `/polish-repo` | repo-auditor | - | .gitignore, .env.example, README, LICENSE generation, secret detection, CLAUDE.md auditing |

</details>

<details>
<summary><b>Claude Code itself</b>: context-management, starter-session-audit</summary>

| Plugin | Commands | Agents | Hooks | What It Does |
|--------|----------|--------|-------|-------------|
| **context-management** | `/manage-context` | context-advisor | - | Context rot detection, compaction timing, branching strategy, sub-agent isolation |
| **starter-session-audit** | `/starter-session-audit` _(skill, only when typed)_ | - | - | End-of-session audit. Scans conversation for uncaptured corrections, preferences, decisions; proposes where to save each. |

</details>

<details>
<summary><b>External plugins</b>: svg-forge, orrery, foreman, zoetrope, farrier, tidemark</summary>

<br>

Listed here, built and validated in their own repos. The marketplace entry points at the repo, so the install fetches what that repo has now, also when the version noted in `marketplace.json` is older.

| Plugin | Skills | Agents | Hooks | What It Does |
|--------|--------|--------|-------|-------------|
| **[svg-forge](https://github.com/Sagargupta16/svg-forge)** | `animated-svg`, `motion-scene`, `svg-audit` | svg-designer | - | Animated SVGs that render everywhere: README cards, banners, loaders and diagrams that survive GitHub's image proxy, plus React and Motion scenes. Ships a generator with contrast-checked themes, a WCAG contrast validator and a frame renderer. The scripts need Python 3.12+. |
| **[orrery](https://github.com/Sagargupta16/orrery)** | `orrery` | planner, kind-router, diagram-author, image-importer, patch-proposer, accuracy-reviewer, conventions-reviewer, flow-reviewer, legibility-reviewer | validate-spec, subagent-gate | Architecture, system design and business flow diagrams from a short YAML spec with the official AWS, Azure, Google Cloud, Kubernetes, GitHub and IBM icons plus thousands of tech logos, rendered to SVG, PNG, draw.io, React TSX, HTML and design documents. Bundled CLI (Node 22+), a validator with fixes, `/orrery:draw`, `/orrery:doc`, `/orrery:import-image` and a measured `/orrery:review` loop. [Gallery](https://sagargupta.online/orrery/gallery/). |
| **[foreman](https://github.com/Sagargupta16/foreman)** | `dispatch`, `new-agent` | scout, mechanic, researcher, builder, writer, reviewer, verifier, architect, debugger, specialist | capture (optional, off by default) | Splits a task into subtasks, hands each one to a predefined agent type and picks Haiku, Sonnet, Opus or Fable for it by the kind of work, then runs them in dependency waves and verifies once. A script checks every plan before any agent starts, a run log suggests route changes, and `/foreman:new-agent` scaffolds and lints new agents and agent plugins. Needs Python 3.12+. |
| **[zoetrope](https://github.com/Sagargupta16/zoetrope)** | `zoetrope` | zoetrope-builder, zoetrope-reviewer | - | Short videos made from code: a storyboard you approve, a proof, a fresh-eyes review, a render and a final review, with every frame a pure function of time and coded QA checks on the file. Its style cards go from product launches and explainers to 9:16 reels, game parodies and one real 3D character. Needs uv and ffmpeg. |
| **[farrier](https://github.com/Sagargupta16/farrier)** | `fix` | checker | - | Repairs a Claude Code setup that has aged: finds dead paths, contradictions, stale facts and overgrown text in `CLAUDE.md`, `AGENTS.md`, rules, skills, agents and memory notes, fixes working copies and has a second reader compare them. Then it tests old against new with your own prompts in isolated sessions, goes live only after your yes, and puts every file back with one command if you want it undone. Needs Python 3.9+; the test sessions run on your own login and count as normal usage. |
| **[tidemark](https://github.com/Sagargupta16/tidemark)** | `help` | - | the box (one hooks module) | Shows how far each ask is, right above the prompt: the steps finished of the steps planned, the time spent, and the time left as a range that learns from your own past asks. Asks waiting in line and background agents show too, and an open question or permission stops the clock. For the terminal and the Code tab of the Desktop app. Needs Claude Code 2.1.337+. |

</details>

### Component Types

| Type | Count | What It Does | When It Runs |
|------|-------|-------------|--------------|
| **Skills** | 16 | Background knowledge and workflows | When a request fits the description. `renovate-triage` and `starter-session-audit` only when you type their name |
| **Commands** | 16 | Slash commands (`/commit`, `/test`, etc.) | When you type one |
| **Agents** | 11 | Autonomous sub-conversations for code review, debugging, scanning | When Claude hands one a job, or you ask for it |
| **Hooks** | 6 | Shell scripts registered in the plugin's `hooks/hooks.json` (block secrets, check commit messages, etc.) | On every tool call they watch |

Counts cover the 16 plugins in this repo; external plugins carry their own counts.

---

## Installation

<details open>
<summary><b>Claude Code, from your shell</b></summary>

```bash
claude plugin install dev-rules --marketplace Sagargupta16/claude-skills
```

Put any name from the table in place of `dev-rules`. This adds the marketplace and installs the plugin, and needs [Claude Code 2.1.292 or later](https://code.claude.com/docs/en/plugins/install). Start a new session, or run `/reload-plugins` in an open one. The Desktop app and the VS Code extension on the same computer have the plugin too.

The next one is shorter, because the marketplace is known now:

```bash
claude plugin install debug-triage@sagar-dev-skills
```

</details>

<details>
<summary><b>Claude Code, inside a session</b></summary>

```text
/plugin marketplace add Sagargupta16/claude-skills
/plugin install dev-rules@sagar-dev-skills
```

`/plugin` alone opens a browser with all of them.

</details>

<details>
<summary><b>For everyone in a project</b></summary>

```bash
claude plugin install dev-rules@sagar-dev-skills --scope project
```

This writes the plugin into `.claude/settings.json`, which you commit. Each teammate adds the marketplace and runs the same command once in their clone.

</details>

<details>
<summary><b>The install line of every plugin</b></summary>

<br>

Take the lines you want. Inside a session, write `/plugin install` in place of `claude plugin install`.

```bash
claude plugin marketplace add Sagargupta16/claude-skills

claude plugin install dev-workflow@sagar-dev-skills
claude plugin install dev-rules@sagar-dev-skills
claude plugin install farm-stack@sagar-dev-skills
claude plugin install docker-deploy@sagar-dev-skills
claude plugin install deps-audit@sagar-dev-skills
claude plugin install oss-contrib@sagar-dev-skills
claude plugin install repo-polish@sagar-dev-skills
claude plugin install refactoring@sagar-dev-skills
claude plugin install git-advanced@sagar-dev-skills
claude plugin install context-management@sagar-dev-skills
claude plugin install diff-explain@sagar-dev-skills
claude plugin install debug-triage@sagar-dev-skills
claude plugin install renovate-triage@sagar-dev-skills
claude plugin install starter-session-audit@sagar-dev-skills
claude plugin install clean-code@sagar-dev-skills
claude plugin install motion@sagar-dev-skills
claude plugin install svg-forge@sagar-dev-skills
claude plugin install orrery@sagar-dev-skills
claude plugin install foreman@sagar-dev-skills
claude plugin install zoetrope@sagar-dev-skills
claude plugin install farrier@sagar-dev-skills
claude plugin install tidemark@sagar-dev-skills
```

</details>

<details>
<summary><b>Update, look inside, remove</b></summary>

```bash
# Get the newest list, then the newest version of one plugin
claude plugin marketplace update sagar-dev-skills
claude plugin update dev-rules@sagar-dev-skills

# What you have, and what one plugin holds and costs in tokens
claude plugin list
claude plugin details dev-rules@sagar-dev-skills

# Switch one off, or take it out and keep the marketplace
claude plugin disable dev-rules@sagar-dev-skills
claude plugin uninstall dev-rules@sagar-dev-skills

# Take out the marketplace, and with it every plugin that came from it
claude plugin marketplace remove sagar-dev-skills
```

Start a new session after an update, or run `/reload-plugins` in an open one: until then it keeps the hooks it started with. Updates come by themselves once you turn on auto-update for this marketplace: `/plugin`, then **Marketplaces**.

</details>

---

## Other Agents

The plugins are written for Claude Code and tested there. In another agent you get a part of them:

| | Claude Code | Codex | Grok Build (formerly Cursor), GitHub Copilot, Gemini CLI |
|---|---|---|---|
| Installed with | `claude plugin install` | `codex plugin add` | `npx skills add` |
| Skills | Yes | Yes | Yes |
| Hooks | Yes | Copied along. Codex runs them once you have [reviewed and trusted](https://learn.chatgpt.com/docs/hooks) them; not tested here | No |
| Commands and agents | Yes | No, they are [not a part of a Codex plugin](https://learn.chatgpt.com/docs/plugins) | No |
| External plugins | Yes | No, see their own repos | No, see their own repos |

<details>
<summary><b>Codex</b></summary>

```bash
codex plugin marketplace add Sagargupta16/claude-skills
codex plugin add debug-triage@sagar-dev-skills
```

It lists the 16 plugins of this repo. Installed with Codex 0.169.1 on 2026-12-31.

</details>

<details>
<summary><b>Grok Build, GitHub Copilot, Gemini CLI and others</b></summary>

```bash
npx skills add Sagargupta16/claude-skills --list
npx skills add Sagargupta16/claude-skills --skill debug-triage -a grok
npx skills add Sagargupta16/claude-skills --skill debug-triage -a github-copilot
npx skills add Sagargupta16/claude-skills --skill debug-triage -a gemini-cli
```

The skill lands in `.agents/skills/` of your project. Leave out `-a` and the [installer](https://github.com/vercel-labs/skills) asks which agents you use.

Copilot CLI can add this marketplace too, but does not install the 16 plugins from it: it looks for them in `plugins/plugins/` (tested with 1.0.129). Use the command above there.

</details>

Which skills make sense without the rest of their plugin (from reading them, not from a test in every agent):

| | Skills |
|---|---|
| On their own | `clean-code`, `debug-triage`, `deps-audit`, `docker-deploy`, `farm-stack`, `git-advanced`, `motion`, `oss-contrib`, `refactoring`, `repo-polish` |
| With a gap | `dev-rules` (the written rules, without the hooks that enforce them), `dev-workflow` (the checklists, without its commands), `diff-explain` and `renovate-triage` (they open with a command that Claude Code runs for them; another agent has to run it itself) |
| Only in Claude Code | `context-management`, `starter-session-audit` |

---

## Tested Guardrail Hooks

<p>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/demo/hooks-demo-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/demo/hooks-demo-light.svg">
  <img alt="Terminal: git push --force origin main is blocked by no-force-push, a commit with a staged Anthropic key is blocked by secret-guard, a commit titled 'update stuff' gets a commit-lint warning, and a force push to a feature branch is allowed" src="docs/demo/hooks-demo-dark.svg" width="100%">
</picture>
</p>

Every line above is real output. [`scripts/demo.sh`](scripts/demo.sh) feeds those four commands to the hooks of `dev-rules` and `git-advanced` in a throwaway repo, and CI fails if what the hooks print stops matching the [committed transcript](docs/demo/hooks-demo.json). The animation is rendered from that transcript with [svg-forge](https://github.com/Sagargupta16/svg-forge); [docs/demo/README.md](docs/demo/README.md) has the commands.

The six hooks run against [`tests/hooks/run.sh`](tests/hooks/run.sh), a table of 146 fixture cases on every pull request. Each case pipes a real payload into the hook on stdin, inside a scratch git repo with real branches, staged blobs, commits and an upstream remote, and expects `block` (exit 2), `warn` (exit 0 with a `systemMessage`) or `allow` (exit 0, silent).

<details>
<summary><b>What the cases cover, and how older releases do on them</b></summary>

| Hook | Plugin | Cases | What they cover |
|------|--------|------:|-----------------|
| secret-guard | dev-rules | 79 | 15 credential forms, `git add` in the same command, `commit -a`, files named in the commit, `git -C`, PowerShell quoting, file names that carry code, false positives |
| no-force-push | dev-rules | 35 | `-f`, `--force-with-lease`, `+refspec`, `src:main`, `HEAD`, `-fu`, `--all`, quoted branch names, PowerShell, feature branches |
| commit-lint | git-advanced | 13 | breaking-change `!`, scopes, unknown types, subjects over 72 chars |
| auto-format | dev-workflow | 7 | formatter detection, a formatter that fails, missing files |
| branch-guard | dev-rules | 6 | `main`, `master`, feature branches, `grep "git commit"` |
| upstream-sync-check | oss-contrib | 6 | no upstream, level, 2 commits behind, look-alike commands |

The same suite can replay any older release with `--ref`, which is how the earlier hook bugs show up as numbers:

| Hooks at | Cases passed | Why the rest fail |
|----------|-------------:|-------------------|
| `v5.2.0` | 43 / 146 | hooks read argv instead of stdin and blocked with `exit 1`, which does not block |
| 5.3.0 (`d4256ed`) | 84 / 146 | `\s` and `\x27` inside `grep -E` brackets, missing token formats, `HEAD` and `-fu` force pushes, `feat!:` |
| 5.4.0 (`83bbe07`) | 84 / 146 | same hooks as 5.3.0 |
| 5.4.1 to 5.12.1 | 104 / 146 | `git add` in the same command, files named in the commit, `commit -S -am`, quoted branch names, the PowerShell tool |
| 5.12.2 and later | 146 / 146 | |

```bash
bash tests/hooks/run.sh              # the hooks in this checkout
bash tests/hooks/run.sh --ref v5.2.0 # the hooks at any git ref
```

</details>

---

## Philosophy

This marketplace encodes an opinionated workflow developed across 60+ repos and active open-source contributions: terse commits, scoped PRs, no force-pushes to main, no `git add .`, no `Co-Authored-By` trailers, real feature verification over "type-check passes," and a 7+/10 quality bar before opening upstream PRs.

Most plugins are language-agnostic and adapt to your stack (Python, Node, Go, Rust, etc.). A few are intentionally narrow:

- **`farm-stack`** -- FastAPI + React + MongoDB only. Skip if you're not on that stack.
- **`clean-code`** -- Python only.
- **`motion`** -- animation in web interfaces.
- **`oss-contrib`, `renovate-triage`** -- assume GitHub + `gh` CLI.
- **`context-management`, `starter-session-audit`** -- about Claude Code itself. Useful if you use Claude Code. Not portable to other AI coding tools.

<details>
<summary><b>The 5.0.0 cull</b></summary>

<br>

This marketplace went from 25 plugins to 14 on 2026-05-13. Removed plugins that duplicated Anthropic-official skills (`planning`, `methodology`, `verification`, `claude-md-generator`), that sat idle (`api-design`, `testing`, `database`, `ci-cd`, `infrastructure`, `performance`, `security-hardening`, `logging-observability`), or that overlapped each other (`documentation`, `session-management`, `monorepo`). See [CHANGELOG.md](CHANGELOG.md) for the full list.

</details>

## Language Support

<details>
<summary><b>Which plugin supports which language</b></summary>

<br>

Plugins marked **Generic** are language-agnostic -- they work the same way in any stack.

**Stack-specific plugins**

| Language | dev-workflow | farm-stack | docker-deploy | deps-audit | repo-polish |
|----------|-------------|-----------|---------------|------------|-------------|
| Python | Yes | Primary | Yes | Yes | Yes |
| Node.js | Yes | Frontend | Yes | Yes | Yes |
| Go | Yes | - | Yes | Yes | Yes |
| Rust | Yes | - | Yes | Yes | Yes |
| C# (Unity) | - | - | - | - | `.gitignore` |
| HCL/Terraform | Formatting | - | - | - | Detected |

**Generic plugins (any language or no language)**

| Plugin | Scope |
|---|---|
| **dev-rules** | Generic -- git safety, secrets, PR workflow, CLAUDE.md authoring |
| **refactoring** | Generic -- code smells, extract/rename/move across any language |
| **git-advanced** | Generic -- rebase, cherry-pick, bisect, conflict resolution |
| **oss-contrib** | Generic -- fork sync, upstream compliance, PR quality bar (assumes GitHub + `gh` CLI) |
| **diff-explain** | Generic -- PR / branch / diff summary |
| **debug-triage** | Generic -- stack trace triage |
| **renovate-triage** | Generic -- batch Renovate PR triage (assumes GitHub + `gh` CLI) |
| **clean-code** | Python only -- naming, comments, functions, DRY, tests |
| **motion** | Web UI only -- CSS and JavaScript animation |
| **context-management** | Claude Code only -- context rot, compaction, sub-agent isolation |
| **starter-session-audit** | Claude Code only -- end-of-session audit for uncaptured learnings |

</details>

## Structure

<details>
<summary><b>Show the files</b></summary>

```text
claude-skills/
├── .claude-plugin/
│   └── marketplace.json          the list that Claude Code reads
├── .github/
│   ├── workflows/{validate,release}.yml
│   ├── ISSUE_TEMPLATE/
│   └── pull_request_template.md
├── plugins/
│   ├── dev-workflow/
│   │   ├── .claude-plugin/plugin.json
│   │   ├── README.md
│   │   ├── skills/dev-workflow/SKILL.md
│   │   ├── commands/{commit,review,test,fix,pr,status,check-pr}.md
│   │   ├── agents/{code-reviewer,debugger}.md
│   │   └── hooks/{hooks.json,auto-format.sh}
│   └── ...                       a skill each, the other parts where they need them
├── configs/
│   ├── settings.template.json
│   └── recommended-plugins.md
├── scripts/
│   ├── validate-plugins.sh
│   ├── check-links.sh
│   ├── demo.sh
│   ├── release-notes.sh
│   └── build_pictures.py         draws docs/readme/
├── tests/hooks/run.sh
├── docs/
│   ├── readme/                   the two pictures at the top
│   ├── demo/                     the hook demo
│   └── diagrams/                 the whole chain, file by file
├── reference.yaml                keyword index of every part
├── CODEOWNERS
├── CONTRIBUTING.md
├── SECURITY.md
├── CHANGELOG.md
├── CLAUDE.md
├── LICENSE
└── README.md
```

</details>

## Companion Plugins

These standalone plugin marketplaces complement this collection:

| Marketplace | Install | What It Does |
|-------------|---------|-------------|
| [claude-cost-optimizer](https://github.com/Sagargupta16/claude-cost-optimizer) | `claude plugin install cost-mode --marketplace Sagargupta16/claude-cost-optimizer` | One command grades your Claude Code setup and prices your last 30 days of usage. Plus a cost-mode skill, a cache-aware calculator and sourced guides. |
| [agent-recipes](https://github.com/Sagargupta16/agent-recipes) | `claude plugin install agent-recipes --marketplace Sagargupta16/agent-recipes` | 66 copy-paste recipes for AI coding agents (Claude Code, Codex, Cursor, Copilot): task prompts as skills, subagents, hooks, MCP configs and AGENTS.md templates |

### Related Tools

Not plugin marketplaces, but built for the same workflow. Each row, here and above, quotes the repo's own GitHub description; where a row adds a sentence, it is a note about how that repo relates to this one.

| Repo | What It Does |
|---|---|
| [skillcheck](https://github.com/Sagargupta16/skillcheck) | Conformance suite for Agent Skills: lint SKILL.md against the spec, run against real agent runtimes, publish a compatibility matrix. This marketplace's CI runs it on every PR. |
| [craftsmanship](https://github.com/Sagargupta16/craftsmanship) | Skills that encode engineering discipline -- plan, guard, verify, review, audit, ship. Compatible with 45+ AI agents via skills.sh. Overlaps this marketplace on review and verification, so pick one rather than loading both. |
| [ai-git-hooks](https://github.com/Sagargupta16/ai-git-hooks) | AI-powered git hooks - auto-review diffs, generate commit messages, scan for secrets. Supports Claude, OpenAI, and Ollama |
| [mcp-toolkit](https://github.com/Sagargupta16/mcp-toolkit) | TypeScript middleware toolkit for MCP servers - authentication, caching, rate limiting, CORS, logging (beta) |
| [awesome-mcp-servers](https://github.com/Sagargupta16/awesome-mcp-servers) | A curated list of MCP (Model Context Protocol) servers, tools, frameworks, and resources |

## Full Setup Guide

Want the complete curated Claude Code setup (plugins + permissions + recommended config)?

1. **Start from the template settings**: [configs/settings.template.json](configs/settings.template.json) turns on every plugin of this marketplace and a few official ones, with permissions. Copy the parts you want into `~/.claude/settings.json`.
2. **Read the recommended plugin stack**: [configs/recommended-plugins.md](configs/recommended-plugins.md) sorts the plugins into tiers by use case, with tips.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on adding new skills, agents, or hooks.

## License

MIT, see [LICENSE](LICENSE).
