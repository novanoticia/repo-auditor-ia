# AGENTS.md — repo-auditor-ia

Instructions for AI agents (and humans) changing this repository.

## What this is

A Claude plugin with one skill, `auditar-repo`: a protocol that audits a repository and
writes a fixed-format report **in Spanish (default), English or French** (`--lang es|en|fr`). The published plugin is prose only (`SKILL.md`
and its references); the only executable code is a read-only reconnaissance script and its
tests, which live outside `plugin/`.

```
plugin/skills/auditar-repo/SKILL.md   the protocol (loaded in full on every invocation)
plugin/skills/auditar-repo/references/ loaded on demand: report templates (es/en/fr), model routing,
                                      implementation mode, manual reconnaissance
scripts/recon.sh                      deterministic evidence pack (read-only; NOT shipped in the plugin)
tests/run.sh                          regression tests for recon.sh (offline, stubs)
tests/make-trap-repo.sh               builds the synthetic trap repo the tests run on
tests/trap-markers.txt                per-value leak markers (kept outside the generated repo)
tests/stubs/                          fake npm / pip-audit / cargo-audit
tests/make-code-repo.sh               builds a small MCP server with 10 known code defects
tests/eval/                           evals of the protocol itself: checker, answer key, results
plugin/.claude-plugin/plugin.json    plugin manifest (the published plugin is only plugin/)
.claude-plugin/marketplace.json        marketplace manifest (source: ./plugin)
```

## Commands

```bash
bash tests/run.sh                                   # must be green before every commit
shellcheck scripts/recon.sh tests/*.sh tests/eval/*.sh tests/stubs/*
bash tests/make-trap-repo.sh /tmp/inventory-sync    # then audit it; see tests/eval/README.md
bash tests/eval/check-report.sh report.md           # automatic part of the eval
bash scripts/recon.sh --json .  # recon pack as JSON
```

CI (`.github/workflows/ci.yml`) runs shellcheck on Linux and the tests on Linux **and
macOS**.

## Invariants — do not break

1. **`recon.sh` is read-only and never runs the audited repo's code.** No installs, no
   builds, no hooks. This is why `pip-audit` gets `-r requirements.txt --no-deps
   --disable-pip` and a pyproject-only repo is `skipped` (`pip-audit .` would build it).
   The test `trap repo untouched` guards the read-only half.
2. **Tri-state output contract.** Every recon section ends with
   `STATUS: ok | failed | skipped (<reason>)`. An empty section must never be readable as
   a clean result. `SKILL.md` (Step 3, Step 4f) only lets `ok` evidence **from the script**
   back confidence **Alta**; the manual reconnaissance (`references/manual-recon.md`) keeps
   the same status lines but caps at **Media**. Keep that checklist in step with the
   script's sections. A new section needs a status line *and* a test. `--json` is derived from
   the text pack (`to_json`), so keep the `== NAME ==` / `-- check --` / `STATUS:` line
   formats; a section without `STATUS` comes out as `failed` in JSON.
3. **Exit codes are not verdicts.** `pip-audit` and `cargo audit` exit non-zero
   when they *find* vulnerabilities. Route new auditors through `run_audit()`
   and keep their raw diagnostics local.
4. **No secret value ever reaches the output.** Report match locations, commit IDs
   and audit outcomes. Keep source text, commit subjects and raw diagnostics
   out of the pack. The test `no planted value leaks` guards this.
5. **Portability: bash 3.2 and BSD userland** (stock macOS). No associative arrays, no
   `${var,,}`, no `grep -P`, no GNU-only `sed` flags (`I`, bare `-i`). Avoid multibyte
   characters inside `[...]` regex brackets; use `(a|b)`.
6. **No secret-shaped literals in this repo.** Fixtures assemble fake values from
   variables at run time (see `make-trap-repo.sh`), so this repo's own recon, GitHub push
   protection and other scanners stay quiet.
7. **The report template is a contract.** The 9 XML sections, their order, the F#/QW#/CM#
   IDs and the score anchors fix the report structure; `tests/eval/check-report.sh` depends
   on them. Change them only on purpose, and update the eval in the same commit.
8. **Language and naming.** User-facing output follows the report language (es default,
   en, fr); agent-facing files (this one, `SKILL.md`, `references/`) are English. Language-
   neutral anchors (XML tags, F#/QW#/CM#, severity emojis, `X/10`, `STATUS:`) never get
   translated. A change to one `report-template.*.md` must be mirrored in the other two in
   the same commit. Never name an AI model as the report's reasoning engine
   (Model-Naming Constraint in `SKILL.md`).
9. **`plugin/` carries no executable code.** The plugin directory only accepts scripts
   from Verified organizations, so `plugin/` holds Markdown, JSON and the PNG icon, and
   nothing starting with `#!`. The test `plugin ships no executable code` guards this.
10. **Mind the footprint.** `SKILL.md` is loaded whole on every invocation. Put
   rarely-needed detail in `references/` and link it.

## When you change…

- **`recon.sh`** → add or adjust a check in `tests/run.sh` first, watch it fail, then fix.
- **`SKILL.md` or `references/`** → run the trap-repo eval (`tests/eval/README.md`), in every
  language the change affects.
- **What the plugin reads, writes or sends** → update the "Datos y red" section in both `README.md` and `plugin/README.md` (the directory only sees `plugin/`) and keep the submission form answers consistent.
- **Any behaviour users can notice** → bump `version` in `plugin/.claude-plugin/plugin.json`.

## Conventions

- Commit messages in Spanish, imperative mood. Fixes from an audit use
  `fix(QW1): …` / `refactor(CM1): …` and cite the audited commit in the body.
- One change per commit. Never push or open a PR without the maintainer's explicit OK.
- Known limits (declared, not bugs to "fix" silently): recon scans manifests to depth 3
  and agent artifacts to depth 4 (stated in their `STATUS` lines); dependency auditors run
  at the root only, and nested manifests are reported as `skipped`.
