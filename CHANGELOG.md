# Changelog

## [5.14.0] - 2027-01-01

### Changed

- **tidemark is listed at 0.3.0**, the version its main installs: each agent at work has a line with its model and time, an ask that has ended says at what time of day, and a row warns when the context is nearly full.

## [5.13.0] - 2027-01-01

### Changed

- **tidemark is listed at 0.2.0**, the version its main installs: a row says what it waits for, such as your permission or your answer, and names the agents at work with what each one does.

## [5.12.3] - 2027-01-01

### Changed

- **tidemark is listed at 0.1.2**, the version its main installs: a step report moves the ask that it names, also when that ask had already answered, and seven smaller fixes to its rows.

## [5.12.2] - 2027-01-01

### Fixed

- **`secret-guard` reads everything a commit would take in, not only what is already staged.** A key passed when `git add` ran in the same command as the commit, when the commit named the file, and with `git commit -S -am`. It now also reads the files of a `git add` in front of the commit and those the commit names, follows `cd` and `git -C`, and understands quotes and paths with spaces. A key in a file that is not part of the commit does not block it. The block message names each file and the pattern, never the value.
- **`secret-guard` checks the first commit of a new repository**, as in `git init; git add .; git commit`. When it cannot, because the folder is not there yet either, it says so.
- **`secret-guard` lets placeholders pass**: `${DB_PASSWORD}` or `changeme` as a password, `postgres:postgres@` in a connection string, and the example access keys of the AWS documentation. It judges each value it finds, so a real key on the same line still blocks.
- **`no-force-push` sees a quoted branch name.** `git push --force origin "main"` passed.
- **The `dev-rules` hooks no longer lose a git command behind a `$` or an assignment.** After `grep "\.py$"` the rest of the line was read as text, and PowerShell's `$out = git push --force origin main` was not seen as a command.
- **The five shell hooks also run for Claude Code's PowerShell tool.** They matched `Bash` only, so nothing checked a command on a Windows setup where Claude uses PowerShell.
- **`auto-format` names Biome's npm package in full**, `@biomejs/biome`, when it runs it through `npx`. An installed Biome runs as before.
- **The three `dev-rules` hooks are faster**: on Windows, 0.15 s instead of 0.6 s together for a command without `git`, and 0.4 s instead of 1.1 s for a clean commit. They share one reader, `hooks/lib/git-commands.sh`.
- **Copilot CLI can install the 16 plugins.** `metadata.pluginRoot` is gone from `marketplace.json`: Claude Code ignores it for paths that start with `./`, and Copilot CLI put it in front of them and looked in `plugins/plugins/`.

### Changed

- **svg-forge is listed at 0.4.1, orrery at 0.15.2, foreman at 0.4.3, zoetrope at 2.13.2 and farrier at 0.1.2**, the versions their main branches install, with descriptions that match.
- The hook table in `tests/hooks/run.sh` has 173 cases instead of 88.

## [5.12.1] - 2026-12-31

### Changed

- **tidemark is listed at 0.1.1**, the version its main installs: an ask keeps its row when the Desktop app puts a note of its own in front of your words.

## [5.12.0] - 2026-12-31

### Added

- **`tidemark`, how far each ask is, right above the prompt.** One row per ask shows the steps finished of the steps planned, the time spent, and the time left as a range that learns from your own past asks. Asks waiting in line and background agents show too, and an open question or permission stops the clock. One hooks module and one help skill, for the terminal and the Code tab of the Desktop app. It lives in [Sagargupta16/tidemark](https://github.com/Sagargupta16/tidemark) and is listed at 0.1.0 with a github source, so `/plugin install tidemark@sagar-dev-skills` fetches it from that repo. README table and install line, `reference.yaml`, the settings template, the recommended stack and the `how-it-works` diagram follow.

## [5.11.0] - 2026-12-29

### Added

- **`farrier`, repairs for a Claude Code setup that has aged.** It finds dead paths, contradictions, stale facts and overgrown text in `CLAUDE.md`, `AGENTS.md`, rules, skills, agents and memory notes, repairs working copies and has a second reader compare them. Then it tests old against new with your own prompts, goes live only after your yes, and puts every file back with one command if you want it undone. One skill and one agent. It lives in [Sagargupta16/farrier](https://github.com/Sagargupta16/farrier) and is listed at 0.1.1 with a github source, so `/plugin install farrier@sagar-dev-skills` fetches it from that repo. README table and install line, `reference.yaml`, the settings template, the recommended stack and the `how-it-works` diagram follow.

## [5.10.3] - 2026-11-13

### Changed

- **zoetrope is listed at 2.7.0**, the version its main installs: a guide to image plates, the faster route for photo-like videos (pictures from a local or hosted image model, animated and captioned by the engine).

## [5.10.2] - 2026-11-12

### Changed

- **foreman is listed at 0.4.0**, the version its main installs: writers may not weaken a test to pass, a proof gate for the reviewer, an optional hook that records each agent run, and cost in the run log.

## [5.10.1] - 2026-11-12

### Changed

- **zoetrope is listed at 2.6.1**, the version its main installs: a plugin icon and neutral wording.

## [5.10.0] - 2026-11-12

### Added

- **`zoetrope`, short videos made from code.** A brief becomes a storyboard you approve, then a proof, a fresh-eyes review, a render and a final review; every frame is drawn in Python as a pure function of time, and 60 coded QA checks run on the file. One skill with 40 style cards and two agents. It lives in [Sagargupta16/zoetrope](https://github.com/Sagargupta16/zoetrope) and is listed at 2.6.0 with a github source, so `/plugin install zoetrope@sagar-dev-skills` fetches it from that repo. README table and install line, `reference.yaml`, the settings template, the CLAUDE.md inventory and the `how-it-works` diagram follow.

## [5.9.0] - 2026-11-12

### Removed

- **The external short-video plugin is no longer listed.** Its repo was deleted; the skill continues as `zoetrope` (listed in 5.10.0). Its entry, the README table row and install line, the settings template, the `reference.yaml` index, the CLAUDE.md inventory and the `how-it-works` diagram drop it, and the marketplace description names foreman in its place. Anyone who installed it from this marketplace should uninstall it.

## [5.8.0] - 2026-11-11

### Added

- **`foreman`, the fourth external plugin.** It splits a task into subtasks, hands each one to a predefined agent type and picks Haiku, Sonnet, Opus or Fable for it by the kind of work, then runs the subtasks in dependency waves and verifies once. A script checks every plan before any agent starts (overlapping file ownership, a model above the route with no written reason), a run log turns finished runs into route suggestions, and big plans compile to a Workflow script. Two skills (`dispatch`, `new-agent`) and ten agents: scout, mechanic, researcher, builder, writer, reviewer, verifier, architect, debugger and specialist. It lives in [Sagargupta16/foreman](https://github.com/Sagargupta16/foreman) and is listed with a `{"source": "github", "repo": "Sagargupta16/foreman"}` entry at 0.3.1, so `/plugin install foreman@sagar-dev-skills` fetches it from that repo. README "External Plugins" table, install line, `reference.yaml` index, the settings template and the CLAUDE.md inventory follow, and the `how-it-works` diagram is re-rendered from its spec.

### Fixed

- **The README version badge and the `reference.yaml` stamp still said 5.7.1.** Both now follow `metadata.version`.

## [5.7.2] - 2026-11-02

### Changed

- **The short-video plugin was renamed in the marketplace.** Its entry, the marketplace description, the README table and install line, the settings template and `reference.yaml` all use the new name, and the `how-it-works` diagram is re-rendered from its spec. (That plugin is now `zoetrope`, listed in 5.10.0.)

## [5.7.1] - 2026-11-01

### Fixed

- **External plugin entries said older versions than they install.** Their `github` sources carry no `ref`, so `/plugin install` fetches each repo's `main`. The short-video plugin was listed at 0.1.0 while its main is 0.1.1, and `orrery` at 0.12.1 while its main is 0.12.2. Both entries now carry those versions. orrery's main holds 0.12.2 (its changelog dates it 2026-10-27) but has no `v0.12.2` tag or release yet. `svg-forge` already matched, at 0.3.0. The version badge and the `reference.yaml` stamp follow.

## [5.7.0] - 2026-11-01

### Added

- **The short-video plugin, the third external plugin (now `zoetrope`).** Short videos made from code: a brief becomes a storyboard you approve, then a proof, a fresh-eyes review, a render and a final review bound to the file's content hashes. Every frame is drawn in Python as a pure function of time, the music and sound effects are synthesized in numpy and mastered to -14 LUFS, and 58 coded QA checks run on the file. One skill with six styles (signal, ledger, blueprint, marquee, pulse, cartridge) and two agents, builder and reviewer. It lives in Sagargupta16/the short-video plugin and is listed with a `{"source": "github", "repo": "Sagargupta16/the short-video plugin"}` entry at 0.1.0, so `/plugin install the short-video plugin@sagar-dev-skills` fetches it from that repo. README "External Plugins" table, install line, `reference.yaml` index, the settings template and the CLAUDE.md inventory follow.

## [5.6.1] - 2026-10-25

### Fixed

- **External plugin entries were several releases behind.** `svg-forge` was listed at 0.2.0 while its repo released 0.3.0 on 2026-10-18, and `orrery` at 0.7.0 while its repo released 0.12.1 on 2026-10-24. The orrery entry also still described the 0.7.0 plugin: one command and three reviewer agents. It now lists `/orrery:draw`, `/orrery:doc`, `/orrery:import-image` and `/orrery:review`, and the planner, diagram-author, image-importer and patch-proposer agents beside the four reviewers. The svg-forge entry now names its 14 kinds, 15 themes, WCAG contrast validator and frame renderer. README "External Plugins" table, the version badge, the `reference.yaml` stamp and the CLAUDE.md inventory follow.

## [5.6.0] - 2026-10-18

Every hook bug fixed in 5.3.0 and 5.4.1 was found by hand, by piping payloads in during an audit. This release turns those probes into a suite that runs on every pull request, puts a demo built from real hook output at the top of the README, and makes each marketplace version a GitHub Release.

### Added

- **Hook test suite, `tests/hooks/run.sh`.** 88 fixture cases across all six hooks: secret-guard 31, no-force-push 28, commit-lint 12, auto-format 7, branch-guard 5, upstream-sync-check 5. Each case pipes a real payload into the hook on stdin inside a scratch git repo (real branches, staged blobs, commits, a local bare repo as `upstream`, stub formatters on `PATH`) and expects `block` (exit 2 with a reason), `warn` (exit 0 with one `systemMessage` object) or `allow` (exit 0, silent). `--ref <commit>` replays the suite against an older release's hooks: `v5.2.0` passes 31 of 88, 5.3.0 and 5.4.0 pass 71 of 88, 5.4.1 and this release pass 88 of 88. Fake secrets are assembled from split strings, so the file holds no literal token. Runs in `validate.yml`.
- **README demo from real hook output.** `scripts/demo.sh` drives the hooks through four commands in a throwaway repo (a force push to `main`, a commit with a staged Anthropic key, a commit titled `update stuff`, a force push to a feature branch) and prints what they said and the exit codes. `docs/demo/hooks-demo.json` is that transcript, rendered into dark and light animated SVGs with svg-forge's `typing` kind. CI fails if the hooks' output stops matching the committed transcript. `docs/demo/README.md` has the regenerate commands.
- **Release workflow, `.github/workflows/release.yml`.** After `Validate Plugins` passes on a push to `main`, it reads `metadata.version` and, when `v<version>` has no release yet, tags that commit and publishes a GitHub Release with the version's CHANGELOG section as notes. Only `v5.2.0` had been tagged; 5.3.0 through 5.5.0 never were. `scripts/release-notes.sh <version>` extracts the section and fails on a missing or empty one.
- **README: "Tested guardrail hooks" and "Where to start".** The demo, the per-hook case table, the replay table by release, and the four plugins to try first.

### Changed

- **CONTRIBUTING:** hook changes add a row to the test suite; releases are automatic, so the manual `git tag` step is gone. **CLAUDE.md** and the PR template list the new gates. `reference.yaml` gains a `tooling` index and its version stamp, left at 5.4.1 by 5.5.0, now matches.

## [5.5.0] - 2026-10-18

### Added

- **`orrery`, the second external plugin.** Animated architecture and system design diagrams from a short YAML spec, drawn with the official AWS, Azure, Google Cloud, Kubernetes, GitHub and IBM icons, laid out by ELK and rendered to SVG, PNG, draw.io, React TSX and HTML. One skill with a bundled CLI, the `/orrery:review` command and three reviewer agents. It lives in [Sagargupta16/orrery](https://github.com/Sagargupta16/orrery) and is listed with a `{"source": "github", "repo": "Sagargupta16/orrery"}` entry at 0.7.0, so `/plugin install orrery@sagar-dev-skills` fetches it from that repo. README "External Plugins" table, install line, `reference.yaml` index and the settings template follow.

## [5.4.1] - 2026-10-18

Guardrail fixes found by feeding the hooks real commands and staged files, plus README work.

### Fixed

- **`secret-guard` missed single-quoted secrets and most connection strings.** Its patterns used `\s` and `\x27`, neither of which `grep -E` understands inside a bracket expression: `[^/\s]` excluded the letter `s`, and `["\x27]` matched `"`, `\`, `x`, `2` and `7` instead of a single quote. So a password or secret assigned in single quotes, a MongoDB or `mongodb+srv` URI with a user and password in it, and a Postgres URI with credentials all committed without a block, and a double-quoted password whose value was the single letter `x` slipped through because `x` was in the excluded set. The patterns now use `[[:space:]]` and a literal quote. Added the `postgresql://` scheme, OpenAI `sk-proj-` / `sk-svcacct-` / `sk-admin-` keys, Anthropic `sk-ant-` keys and GitHub `github_pat_` fine-grained tokens, none of which the old list caught. `dev-rules` 4.4.1.
- **`no-force-push` allowed two common forms of force push to `main`.** `git push --force origin HEAD` from `main` named the target `HEAD`, which never matched a protected branch, and a short-flag bundle such as `git push -fu origin main` was skipped as an unknown option. `HEAD` and `@` now resolve to the checked-out branch, and any short-flag bundle containing `f` counts as a force. `git push --force origin HEAD` from a feature branch is still allowed.
- **`commit-lint` flagged valid breaking-change commits.** `feat!: ...` and `fix(api)!: ...` are valid Conventional Commits, but the regex had no room for the `!`, so every breaking-change commit (this repo's own 5.0.0 commit included) got a format warning. `git-advanced` 4.1.1.
- **`svg-forge` entry** listed version `0.1.0`; its repo released `0.2.0` on 2026-10-11.
- **README version badge** read 5.3.0 through the whole 5.4.0 release.

### Added

- **README: Quick start and How It Works.** A two-line install that says what you get, a Mermaid diagram of how the marketplace, plugins, hooks and Claude Code fit together, the design decisions behind it, and the local gate commands.

## [5.4.0] - 2026-10-10

### Added

- **`svg-forge`, the first external plugin.** Animated SVGs that render everywhere: README cards, banners, loaders and diagrams that survive GitHub's image proxy, plus React and Motion scenes. Three skills (`animated-svg`, `motion-scene`, `svg-audit`), the `svg-designer` agent, a generator with timing presets and a validator. It lives in [Sagargupta16/svg-forge](https://github.com/Sagargupta16/svg-forge) and is listed here with a `{"source": "github", "repo": "Sagargupta16/svg-forge"}` entry, so `/plugin install svg-forge@sagar-dev-skills` fetches it from that repo. README "External Plugins" table, install line, `reference.yaml` index and the settings template follow.

### Changed

- **`validate-plugins.sh` understands external sources.** A plugin whose `source` is an object is checked for a `github` source with an `owner/name` repo instead of a local directory; its skills are validated by its own repo's CI. Previously an object source was stringified into a bogus directory path.

## [5.3.0] - 2026-09-06

All six hooks this marketplace ships were inert. None of them were registered, so Claude Code never ran any of them -- including the `dev-rules` guardrails advertised as blocking secrets and force pushes. Three more defects sat underneath: the scripts read their input from positional arguments (Claude Code passes JSON on stdin), they used `exit 1` to block (only `exit 2` blocks), and the warn-only ones reported with a bare `echo`, which on a tool event reaches the debug log and nobody else. Anyone who installed `dev-rules` for `secret-guard` or `no-force-push` had zero protection while believing they were covered.

### Added

- **`hooks/hooks.json` in `dev-rules`, `dev-workflow`, `git-advanced`, and `oss-contrib`.** Registers each shipped script against a real event and matcher through `${CLAUDE_PLUGIN_ROOT}`. Hook scripts are never auto-discovered; without this file they do nothing.
- **`scripts/check-links.sh`.** Resolves every relative markdown link across all tracked `*.md` and reports how many targets it skipped for pointing outside the repo, so the size of its blind spot is on the record. External URLs and bare anchors are skipped. Replaces the inline CI step.
- **README: "Update, inspect, or remove" section.** Documents `/plugin marketplace update`, `/plugin update`, `/plugin uninstall`, `/plugin marketplace remove`, and how to check the installed version. Previously only `add` and `install` were documented.
- **README: "Related tools" table.** Links the sibling repos built for the same workflow, including `skillcheck`, which this repo's own CI has been running uncredited.
- **CONTRIBUTING: rewritten "Hook Format" section.** Registration format, event names, reading the JSON payload from stdin, gating on the event and tool, the exit-code table, and how a warn-only hook actually reaches the user.

### Fixed

- **All six hooks now read the tool call as JSON on stdin.** `auto-format` took the file path from `$1` and `no-force-push` took the command from `$*`; both are always empty under the real contract, so `auto-format` formatted nothing and `no-force-push` allowed every push.
- **`secret-guard` and `no-force-push` block with `exit 2`, reason on stderr.** `exit 1` is a non-blocking error, so both guardrails failed open even once registered.
- **Warn-only output goes through `systemMessage`.** `branch-guard`, `commit-lint`, `upstream-sync-check`, `auto-format`, and the jq-missing notices in the two guards all wrote to stdout and exited 0. On `PreToolUse` and `PostToolUse` that only reaches the debug log, so the warnings were invisible. Each now prints a single `{"systemMessage": ...}` object, which is the documented way to show the user a message. `auto-format` also discards the formatter's own chatter, which would otherwise sit in front of the JSON and turn it back into ignored plain text.
- **`no-force-push` reads the push target, not just the checked-out branch.** `git push --force origin main` from a feature branch, `git push origin +main`, `git push --force origin feat/x:main`, and `git push --force --all` were all allowed, because the hook only looked at `git branch --show-current`. It now parses the refspec, treats a leading `+` as a force on its own, and no longer blocks `git push --force origin feat/x` from main.
- **`secret-guard` covers `git commit -a` and `-am`.** It scans the staged blobs, so a secret staged and then edited out of the working copy is still caught, and one sitting only in an unstaged copy is no longer blocked in error. But `-a` stages every tracked modification as part of the commit, so those working-tree copies are now scanned too when the command passes `-a` / `--all`. Filenames are read NUL-separated, so paths containing spaces work. Dropped the dead `-n` from `grep -lEn`.
- **`auto-format` no longer exits 1 when the formatter is absent.** `format_with` returned 1 on a missing tool, which tripped `set -e` and surfaced a hook error on every `.go`, `.rs`, `.sh`, or `.tf` edit on a machine without that formatter.
- **Hooks matched on `Bash` gate on the event, the tool, and the statement.** A `Bash` matcher fires on every shell call, and matching the raw command text is not enough: `grep -rn "git commit" docs/` contains `git commit`, so `secret-guard` blocked a read-only grep, and `echo "never git push -f here"` tripped `no-force-push`. Each hook now checks `hook_event_name` and `tool_name`, then splits the command on shell separators and requires the statement to start with `git` or `gh`.
- **Hook header comments name real events.** Five scripts documented `PreToolCall` / `PostToolCall`, which do not exist. The plugin READMEs carried the same names.
- **CI "broken internal links" step could never fail.** Its counter incremented inside a subshell, so `exit $errors` always exited 0, and its second `grep` re-extracted badge URLs that the first pass had excluded -- 4 false positives on the current README. Now a real check across 77 markdown files, verified to fail on a broken link.
- **All 16 command files use `user-invocable`, not `user_invocable`.** `user-invocable` is the field name Claude Code documents; the underscore form is a silent typo it never reads. Because the field defaults to `true` both spellings behaved identically, so this is hygiene rather than a functional fix. The validator now errors on the underscore instead of asking for it.
- **README version badge** read 5.1.0 while the marketplace was at 5.2.0.
- **README structure diagram** said "13 more plugins", left over from the 14-plugin era.
- **`reference.yaml`** carried a `Version: 5.1.0` stamp through the whole 5.2.0 release, and its `categories` map was never updated when `clean-code` and `motion` landed in 5.1.0: `clean-code` was missing from `development` and the `frontend` category (motion) was absent entirely.
- **`motion` SKILL.md** declared a top-level `version: 2.1.1` -- not a valid frontmatter key, and inherited from the upstream skill rather than describing this plugin. The upstream provenance stays in `metadata.authors`.
- **CONTRIBUTING step 4** told contributors to use a bare directory name as the marketplace `source`, the exact format removed in 4.2.1 for breaking `plugin install`.
- **CONTRIBUTING versioning** said new plugins enter at `4.0.0`; the six added since all entered at `1.0.0`.
- **`context-management` README** used a `claude plugin add sagar-dev-skills/context-management` form that matches nothing else in the repo.
- **Issue template contact link** pointed at Discussions, which is disabled on the repo. Now points at the installation docs and the contributing guide.
- **`configs/recommended-plugins.md`** said Rust had no official LSP plugin. `rust-analyzer-lsp` exists; the table now lists all 13 language servers in the official marketplace.

### Changed

- **`scripts/validate-plugins.sh`** errors when a plugin ships hook scripts with no `hooks/hooks.json`, when a script is not referenced by that file, when the manifest is not valid JSON, when a manifest entry points at a script that does not exist, and when a manifest key is not one of the events Claude Code dispatches. The last two are what a bare registration check misses: a manifest can name `PreToolCall` or a deleted script and look fine.
- **Version bumps**: `dev-rules` 4.4.0, `dev-workflow` 4.4.0, `oss-contrib` 4.4.0, `git-advanced` 4.1.0 (hooks now execute -- a behavior change, not a doc fix); `context-management` 4.2.1, `deps-audit` 4.0.1, `docker-deploy` 4.1.1, `farm-stack` 4.1.1, `refactoring` 4.0.1, `repo-polish` 4.3.1, `motion` 1.1.1 (frontmatter and doc fixes).

### Known limits

- `check-links.sh` skips link targets that resolve outside the repo, so `CLAUDE.md`'s four links into the parent workspace cannot fail CI. They are broken for anyone who clones this repo on its own. The check prints the skipped count on every run rather than hiding it.
- `auto-format`'s JS/TS branch runs `npx biome` / `npx prettier`, so on a project with a biome or prettier config but no local install, `npx` fetches the package from the registry. Non-JS formatters are skipped when absent.

### Note for existing users

Run `/plugin marketplace update sagar-dev-skills` and restart Claude Code. Hooks load at session start, so a refreshed `hooks.json` does not apply to the session you update from. The hooks need `jq` on your PATH to read their input; without it the two guards say so once and stand down rather than blocking.

## [5.2.0] - 2026-07-07

Prompt rework for current Claude models (Fable 5 / Opus 4.8 / Sonnet 5 generation), following Anthropic's updated prompting guidance: strong instruction-following means pressure framing (ALL-CAPS MUST/NEVER walls, `<important>` tags) now causes overtriggering, and verification steps should prove behavior, not syntax. Rewording only -- no plugins removed, no behavior redefined beyond the notes below.

### Changed

- **clean-code** (1.1.0): removed the mandatory drive-by-cleanup steps ("identify at least one small cleanup opportunity" on every task). Cleanup now applies when the task is cleanup (review/refactor asks) or to new code being written -- it no longer expands diffs with unrequested adjacent-code edits. Frontmatter trigger narrowed to match.
- **motion** (1.1.0): `references/add-motion.md` no longer hard-requires the external `/impeccable` command (not shipped by this marketplace); preparation is now conditional on the toolkit being installed. The CRITICAL-framed `prefers-reduced-motion` mandate now defers to the project's stated motion policy, consistent with the policy gate already in SKILL.md.
- **dev-rules** (4.3.0): replaced the `<important>`-tag authoring guidance with current-model advice (state rules once plainly; enforce mechanical rules via hooks). PR workflow step 4 now scopes "comment back on the PR" to your own repos -- commenting on upstream/fork PRs requires explicit go-ahead.
- **repo-polish** (4.3.0): CLAUDE.md audit table no longer references the nonexistent `/scaffold-claude-md` command (points at built-in `/init` instead) and the `<important>`-tags row was replaced with plain-statement + hooks guidance.
- **docker-deploy** (4.1.0): `/dockerize` verification now attempts a real `docker compose build` instead of stopping at `docker compose config` (YAML-syntax-only), and reports config-only validation explicitly when Docker is unavailable.
- **farm-stack** (4.1.0): `/scaffold-farm` gained a smoke-test step (uvicorn boots, `/health` returns 200, pytest collects) with an explicit "unverified" report when the environment can't run it.
- **starter-session-audit** (1.1.0): routing examples updated -- always-on rules may live at user-level `~/.claude/rules/`, and the stale SESSIONS.md example was dropped.

## [5.1.0] - 2026-06-12

### Added

- **clean-code plugin** (skill only). Boy Scout Rule plus Robert C. Martin's complete Clean Code catalog for Python -- naming (N), comments (C), functions (F), general/DRY (G), and tests (T) rule chapters that load on demand, with violations flagged by rule ID. Promoted from a local user-level skill; content is fully generic.
- **motion plugin** (skill only, user-invocable as `/motion audit|add|fix`). Animation work in three modes: audit motion code against Disney's 12 principles with file:line findings, add purposeful micro-interactions, or fix animation performance (compositor-only properties, layout thrashing, scroll-linked motion). Adapted under MIT from raphael-salaja's 12-principles-of-animation and pbakaus/impeccable. Promoted from a local user-level skill; the one user-specific rule (a personal never-reduce-motion preference) was generalized to "respect the project's stated motion policy."

### Fixed

- `configs/recommended-plugins.md` and `configs/settings.template.json` still referenced 8 plugins removed in the 5.0.0 cull -- every one of those `/plugin install` commands failed. Both configs now match the current roster.
- `reference.yaml` stats and the CLAUDE.md totals line undercounted components (actual at 5.1.0: 16 plugins, 16 skills, 16 commands, 11 agents, 6 hooks, 90 files).

## [5.0.0] - 2026-05-13

**BREAKING CHANGE.** Marketplace reduced from 25 to 14 plugins. Anyone who installed a removed plugin via `/plugin install <name>@sagar-dev-skills` will need to uninstall or switch to an Anthropic-official alternative. See the `superpowers`, `claude-md-management`, and `agent-skills` marketplaces for drop-in replacements on most removed plugins.

### Removed

Fifteen plugins removed as part of a focus pass. Three reasons:

- **Duplicated Anthropic-official skills** (low unique value):
  - `planning` -- superseded by `superpowers:writing-plans` + `superpowers:brainstorming`
  - `methodology` -- superseded by `superpowers:test-driven-development`
  - `verification` -- superseded by `superpowers:verification-before-completion`
  - `claude-md-generator` -- superseded by `claude-md-management:claude-md-improver`

- **Sat unused** (no adoption signal in 4 weeks after launch):
  - `api-design`, `testing`, `database`, `ci-cd`, `infrastructure`
  - `performance`, `security-hardening`, `logging-observability`

- **Overlapped other marketplace plugins**:
  - `documentation` -- overlapped `repo-polish`
  - `session-management` -- overlapped `context-management`
  - `monorepo` -- narrow CLAUDE.md-loading detail now in `context-management`

Git history preserves all removed content. Reinstall by checking out commit `402d202` (the last pre-cull commit) if needed.

### Added

Four plugins promoted from personal workspace (all generic, de-personalized, version `1.0.0`):

- **diff-explain** -- one-paragraph plain-English summary of what a diff does. Groups by concern, flags risks.
- **debug-triage** -- cause-fix-test triage from a pasted stack trace. No lectures, four-line output.
- **renovate-triage** -- batch-triage open Renovate PRs across all your repos. Uses `!` dynamic context injection.
- **starter-session-audit** -- end-of-session audit scanning for uncaptured corrections, preferences, decisions. Never writes without approval. Adapted from a community template.

### Changed

- **Marketplace version**: 4.3.0 -> 5.0.0 (major bump due to plugin removal).
- **README.md**: restructured categories (Development Essentials / Stack-Specific / Security & Dependencies / Open Source and Maintenance / Claude Code Meta), updated Philosophy section with cull rationale, language matrix reduced to relevant plugins.
- **CLAUDE.md**: updated plugin count to 14 and regenerated inventory table.
- **reference.yaml**: regenerated with 14 plugins, 14 commands, 10 agents, 8 hooks.

### Stats

| Metric | 4.3.0 | 5.0.0 | Delta |
|---|---|---|---|
| Plugins | 25 | 14 | -11 |
| Skills | 25 | 14 | -11 |
| Commands | 31 | 14 | -17 |
| Agents | 28 | 10 | -18 |
| Hooks | 9 | 8 | -1 |

Net: ~65% reduction in content surface area. Higher uniqueness per plugin. Every remaining plugin is either in active local use or a hard-to-find capability (`renovate-triage`, `starter-session-audit`).

---

## [4.3.0] - 2026-05-13

### Added

- **Dynamic context injection** in `dev-workflow` and `oss-contrib` commands. Each command now inlines live repo state (git status, diffs, PR template, recent commits, etc.) via the `` !`command` `` pattern from [Anthropic's skill spec](https://code.claude.com/docs/en/skills#inject-dynamic-context). Claude reads grounded data on invocation rather than guessing or re-fetching mid-response. Affects: `/commit`, `/status`, `/review`, `/test`, `/fix`, `/pr`, `/check-pr`, `/sync-upstream`, `/prep-pr`.
- **Governance files** for contributor clarity:
  - `.github/pull_request_template.md` -- change-type picker, validator checkbox, version-bump picker.
  - `.github/ISSUE_TEMPLATE/bug.md` and `plugin-request.md` with `config.yml` redirecting general questions to Discussions.
  - `SECURITY.md` -- scope, reporting address, coordinated-disclosure timeline.
- **Versioning policy** section in `CONTRIBUTING.md` explaining when to bump patch / minor / major at both marketplace and per-plugin scope.

### Changed

- **dev-workflow** bumped to 4.3.0. Commands rewritten to pull live state into the prompt instead of telling Claude to run the commands itself. Tighter checklists on `/commit` (never `git add .`), `/pr` (mandatory Testing section), `/fix` (root-cause-not-symptom structure).
- **oss-contrib** bumped to 4.3.0. `/sync-upstream` now auto-detects fork parent and refuses to auto-rebase feature branches. `/prep-pr` now inlines CONTRIBUTING.md and recent merged PRs for style matching, and enforces the "never comment on upstream PRs without permission" hard rule.
- **CLAUDE.md**: fixed stale "18 plugins" -> 25. Synced component totals to ground truth (31 commands, 28 agents). Clarified that `opus` is accepted by the validator but unused.
- **README.md**: expanded language matrix into two tables -- stack-specific and generic -- so all 25 plugins appear. Synced component counts.
- **reference.yaml**: updated stats to 31 commands / 28 agents / 9 hooks and bumped date.

### Fixed

- **scripts/validate-plugins.sh**: stripped `\r` from python3/node JSON output. On Windows (Git Bash / MSYS), CRLF line endings in the subshell output caused bash `[[ -d ]]` checks to fail for every plugin except the last. Validator now passes cleanly on Windows.
- Added workspace-stacking preamble to `CLAUDE.md` pointing at the multi-repo workspace's root `CLAUDE.md`, `MEMORY.md`, `STATUS.md`, and `.claude/resources/`.

## [4.2.1] - 2026-04-19

### Fixed
- **marketplace.json**: Changed plugin `source` fields from bare names (e.g. `"farm-stack"`) to full relative paths (e.g. `"./plugins/farm-stack"`). The bare-name format relied on `metadata.pluginRoot` resolution, which isn't honored by `claude plugin update` / `claude plugin install` commands in Claude Code CLI 2.1.110, causing "Plugin not found" errors.
- **scripts/validate-plugins.sh**: Updated directory resolution to accept both full-path and bare-name source formats (backwards compatible).

## [4.2.0] - 2026-04-18

### Added
- **7 new plugins** bringing total from 18 to 25, adding workflow and meta-development capabilities:
  - **context-management** -- context rot detection, compaction timing, branching strategy (Continue/Rewind/Clear/Compact/Subagent), sub-agent isolation patterns. Command: `/manage-context`. Agent: `context-advisor` (haiku).
  - **session-management** -- session lifecycle, handoff summaries, multi-session workflows, resume patterns. Command: `/handoff`. Agent: `session-advisor` (haiku).
  - **planning** -- plan mode usage, interview-then-execute, prototype over PRD, plan review. Command: `/plan`. Agent: `plan-reviewer` (sonnet).
  - **verification** -- pre-completion checklists for backend, frontend, infrastructure, and general code changes. Command: `/verify`. Agent: `verifier` (haiku).
  - **claude-md-generator** -- CLAUDE.md templates for Python, React, Terraform, MERN, Go, Rust, and monorepo. `<important>` tag patterns, loading rules. Command: `/scaffold-claude-md`. Agent: `claude-md-auditor` (haiku).
  - **infrastructure** -- Terraform, AWS CDK, CloudFormation best practices, module design, state management, security scanning (checkov, tflint). Command: `/infra-check`. Agent: `infra-reviewer` (sonnet).
  - **monorepo** -- CLAUDE.md loading rules (ancestor/descendant/sibling), workspace organization, cross-package dependencies, convention consistency. Command: `/workspace-check`. Agent: `workspace-auditor` (haiku).

### Changed
- **dev-rules**: Added CLAUDE.md authoring rules (`<important>` tag patterns, length/structure guidelines, conditional important tags), context health guidance (manual compact at 50%, rewind-over-correct, sub-agent isolation). Bumped to 4.2.0.
- **oss-contrib**: Added PR template compliance section (AI disclosure checkboxes, CLA/DCO signing, contributor statements, PR quality bar). Extended common pitfalls table. Bumped to 4.2.0.
- **methodology**: Added prototype-over-PRD workflow (when to prototype, pattern, when NOT to), interview-then-execute pattern (separate planning and execution sessions). Updated decision tree. Bumped to 4.2.0.
- **repo-polish**: Added CLAUDE.md audit checklist (length, structure, conventions, important tags, accuracy). Added Terraform/CDK to project type detection. Bumped to 4.2.0.
- **security-hardening**: Added STRIDE threat modeling table, supply chain security section (typosquatting, post-install scripts, CVE scanning), API security checklist. Extended anti-patterns. Bumped to 4.2.0.
- Marketplace version bumped to 4.2.0. All enhanced plugin plugin.json versions synced.
- README.md updated with new "Workflow and Meta" plugin category, updated counts, infrastructure in language matrix.
- CLAUDE.md plugin inventory table updated (25 plugins, ~28 commands, 29 agents, 9 hooks).
- reference.yaml updated with new plugins, skills, commands, agents, and decision entries.

## [4.1.0] - 2026-04-16

### Added
- **methodology plugin** -- new plugin with TDD, BDD, SDD, plan-driven, and context engineering workflows
  - Skill: decision tree for choosing the right methodology
  - Command: `/methodology` for guided workflow selection
  - Agent: `methodology-coach` (sonnet) for step-by-step execution guidance
- **auto-format hook** for dev-workflow -- detects project formatter (prettier, biome, black, ruff, gofmt, rustfmt, shfmt, terraform fmt) and runs it after file writes
- **threat-db.yaml** reference for security-hardening -- structured threat database with 12 secret patterns, 6 injection patterns, 3 auth weaknesses, 4 config issues, 4 prompt injection patterns, and 3 MCP risks
- **reference.yaml** at repo root -- AI-optimized index mapping keywords to plugin files, commands, agents, hooks, and references

### Changed
- **code-reviewer agent** now includes anti-hallucination verification protocol -- pattern verification with occurrence thresholds and confidence levels (Confirmed/Likely/Possible)
- **security-scanner agent** now includes verification protocol -- false positive prevention for secret detection, vulnerability path tracing, and dependency CVE version checks

## [4.0.0] - 2026-04-15

### Added
- **20 agents** across all 17 plugins for autonomous code review, debugging, test generation, security scanning, and more
  - dev-workflow: `code-reviewer` (sonnet), `debugger` (sonnet)
  - dev-rules: `guardrail-checker` (haiku)
  - testing: `test-runner` (haiku), `test-generator` (sonnet)
  - security-hardening: `security-scanner` (sonnet)
  - deps-audit: `dependency-auditor` (haiku)
  - ci-cd: `ci-fixer` (sonnet)
  - docker-deploy: `dockerfile-optimizer` (haiku)
  - git-advanced: `git-assistant` (sonnet)
  - oss-contrib: `pr-analyzer` (sonnet)
  - repo-polish: `repo-auditor` (haiku)
  - api-design: `api-reviewer` (sonnet), `api-scaffolder` (sonnet)
  - database: `schema-reviewer` (sonnet)
  - documentation: `doc-generator` (haiku)
  - logging-observability: `observability-checker` (haiku)
  - performance: `performance-profiler` (sonnet)
  - refactoring: `refactorer` (sonnet)
  - farm-stack: `farm-scaffolder` (sonnet)
- **8 hooks** across 6 plugins for automated safety guardrails
  - dev-rules: `secret-guard` (blocks commits with secrets), `no-force-push` (blocks force push to main), `branch-guard` (warns on direct main commits)
  - security-hardening: `secret-scanner` (warns on secrets in new files)
  - git-advanced: `commit-lint` (validates conventional commit format)
  - oss-contrib: `upstream-sync-check` (warns if fork behind upstream)
  - database: `migration-guard` (warns on destructive migrations)
  - logging-observability: `debug-log-check` (flags print/console.log in production code)
- Updated validation script to validate agents and hooks exist
- Updated CONTRIBUTING.md with agent and hook guidelines
- Updated CLAUDE.md with complete component architecture

### Changed
- Bumped all 17 plugins from 3.x to 4.0.0
- README.md now documents agents and hooks columns in plugin tables
- All plugin READMEs updated with agents and hooks sections

## [3.1.0] - 2026-04-05

### Added
- `refactoring` plugin: Code smell detection, extract/rename/move patterns, migration strategies (JS->TS, CJS->ESM), safe refactoring workflow, and `/refactor` command
- `documentation` plugin: README structure, ADRs, changelogs, code comment guidelines, docstring patterns, technical specs, and `/write-docs` command
- `git-advanced` plugin: Rebase workflows, cherry-pick, conflict resolution, bisect, stash management, undo operations, reflog recovery, and `/resolve-conflict` command
- `performance` plugin: Profiling workflow, caching strategies, N+1 detection, bundle optimization, connection pooling, benchmarking, and `/optimize` command
- `security-hardening` plugin: OWASP top 10 prevention, security headers, rate limiting, CORS, input validation, password hashing, and `/security-audit` command
- `logging-observability` plugin: Structured logging (structlog/pino/slog), health checks, request correlation IDs, error handling, metrics, and `/setup-logging` command
- Marketplace now has 17 plugins total

## [3.0.0] - 2026-04-05

### Added
- `testing` plugin: Test strategy, framework patterns (pytest, jest/vitest, go test, cargo test), mocking, fixtures, coverage guidance, and `/write-tests` command
- `api-design` plugin: REST API design patterns, URL structure, HTTP conventions, RFC 9457 error format, pagination, authentication, versioning, and `/design-api` command
- `database` plugin: Schema design for Postgres/MongoDB, migration tools (Alembic, Prisma, Drizzle, goose), indexing, query optimization, connection pooling, and `/design-schema` command
- `plugin.json` manifest for every plugin -- makes each plugin self-describing with explicit skill and command listings
- GitHub Actions CI workflow (`validate.yml`) that validates marketplace.json, plugin structure, and skill quality
- Validation script (`scripts/validate-plugins.sh`) enforcing CONTRIBUTING.md quality standards
- `CODEOWNERS` file for automatic PR review assignment
- Example sections in all plugin READMEs showing what each command does in practice
- `CLAUDE.md` for Claude Code context when working in this repo

### Changed
- Version comments added to all hardcoded runtime versions in farm-stack, ci-cd, and docker-deploy skills -- prevents silent staleness
- Base image table in docker-deploy now uses `<version>` placeholders instead of pinned numbers
- Removed `references/airflow.md` from oss-contrib (too project-specific for a generic marketplace)
- Updated oss-contrib SKILL.md to remove airflow reference
- Bumped version to 3.0.0

## [2.1.0] - 2026-04-05

### Added
- `dev-workflow` plugin: 7 everyday commands - `/commit`, `/review`, `/test`, `/fix`, `/pr`, `/status`, `/check-pr`
- `dev-rules` plugin: Auto-activating guardrails for git safety, security, PR workflow, and context optimization
- Anyone installing these plugins gets a complete dev setup via the marketplace - no manual config copying needed

## [2.0.0] - 2026-04-05

### Added
- `ci-cd` plugin: GitHub Actions workflow templates, caching, matrix builds, secrets management, release automation, and CI debugging
- `docker-deploy` plugin: Multi-stage Dockerfiles for Python/Node.js/Go/Rust, compose patterns, image optimization, health checks, and security hardening
- `deps-audit` plugin: Multi-language dependency auditing, vulnerability scanning, outdated package detection, and update strategies
- `CONTRIBUTING.md` with skill quality standards and PR guidelines
- Language support matrix in README
- Shields.io badges in README

### Changed
- All skill descriptions now use "Use when..." format following Anthropic quality standards
- `farm-stack`: Added anti-patterns table, Pydantic v2 model_config, non-root Docker user
- `oss-contrib`: Made generic (removed project-specific hardcoding), added stale PR management, improved fork recovery docs
- `repo-polish`: Removed hardcoded names from templates, added Go/Rust .gitignore templates, added project type detection table
- README overhauled with better plugin table, installation instructions, and structure diagram
- Bumped version to 2.0.0

### Removed
- `portfolio-updater` plugin (too user-specific, not reusable)

## [1.0.0] - 2026-03-16

- Fix stale portfolio path and LICENSE year

## [0.1.0] - 2026-03-14

- Initial Claude Code skills marketplace
- Skills: farm-stack, oss-contrib, repo-polish, portfolio-updater
