# Environment

## Startup

All clients share `CLAUDE.md`; Codex enters through `AGENTS.md`. Read
[cloud-continuation.md](cloud-continuation.md) for cloud inputs and current work.
Check `git status -sb`, `git worktree list`, `git log -1 --oneline`, fetch origin,
and inspect current GitHub issues/PRs. Historical paths, model names and review notes
are not current instructions. Work in the supplied checkout; isolation and reviews
are chosen by the session. No quota service, local memory store or other client is
required. Do not inspect local settings or credentials to discover model identity.

## Dependencies and validation

This is a research repository with no application build. Install Git, authenticated
GitHub CLI, Python 3.11+ and Bash. Private restoration also needs rclone, tar and
sha256sum. Some specialized analysis uses optional Unicorn, Pillow or binutils;
install only what the chosen script needs. Wine, .NET and a game launch are not
needed for static research or migration. A decompilation text dump is not a Ghidra
project; deeper computed-pointer analysis may require setting up Ghidra separately.

**The original executable and its companions** (private; never commit them). The source is the Drive folder
`gdrive:IC2/original/` (`$IC2_DRIVE_ASSETS`). In a fresh cloud session, from this checkout:

```bash
bash scripts/fetch-original-inputs.sh --decompile --ghidra ~/ic2-original
export IC2_DECOMPILE=~/ic2-original/decompile
```

It copies the EXE, DAT and HLP with `rclone copyto`, checks size and SHA-256, refuses a destination inside a Git
repository, never overwrites a file, and exits nonzero unless everything it pins is verified. It needs only the
`gdrive:` remote (injected `RCLONE_CONFIG_GDRIVE_*` variables in the cloud). `--decompile` adds the text extracts
described below and `--ghidra` the existing Ghidra project (about 21 MiB, not pinned); leave them out if not needed.

- **Only `Imperial Conquest 2.exe` is the original** (1,166,336 bytes, sha256 starting `9d753d5d`). The `fast`, `watch`
  and `rollingsave` executables beside it are patched builds. `Imperial Conquest 2 fast.exe` has the same size and
  differs in 2 bytes, so check the hash, never the size or name alone.
- Addresses: PE32 i386, image base `0x400000`, entry point `0x45c300`, `CODE` at `0x401000`.
- **Ghidra in the cloud.** `bash scripts/setup-ghidra.sh` installs Ghidra 12.1.3 (hash-pinned) in `~/tools` and makes a
  working copy of the project in `~/ic2-ghidra`; the fetched project itself is never opened. Keep to 12.1.3, which made
  the project and the pinned dump, unless a separate copy is used for comparison. Run scripts against the copy:

  ```bash
  ~/tools/ghidra_12.1.3_PUBLIC/support/analyzeHeadless ~/ic2-ghidra/project IC2 -process "Imperial Conquest 2.exe" \
    -readOnly -noanalysis -scriptPath ~/ic2-original/decompile/scripts \
    -postScript ExportAllInRange.java ~/ic2-ghidra/out/functions.txt 00401338 0045c300
  ```

- **Checked 2026-12-24:** the project's program carries the original's SHA-256. That export (about 30 seconds) gives
  1,885 functions against 1,881 in the pinned `all_app_functions.txt`: 1,878 are identical, `0045a780`, `0045a9e0` and
  `0045aad4` differ only in how they name calls to the new functions, and `0040a733`, `004481a0`, `004487c4` and `00448aa4` are only in the project. Line numbers
  therefore shift: `:NNNNN` citations always mean the pinned dump, never a new export.

**The private decompilation** (never commit it, never bundle it publicly).
- **Source of truth (owner rule, 2026-11-04): the Drive folder `gdrive:IC2/decompilation/`.** Sessions run on several
  computers and in the cloud, so never assume a local copy exists.
- **When no local cache exists, fetch it with rclone**, passing the existing config by path and never printing it:
  ```bash
  rclone copy gdrive:IC2/decompilation/ ~/ic2-decompile/ --config "$RCLONE_CONFIG"
  ```
- **What it holds:**
  - `all_app_functions.txt`, the pinned Ghidra dump: 59,228 lines, sha256 starting `2018c205`. Every `:NNNNN` line
    citation in the reports refers to it. Check the hash after fetching.
  - the topic extracts, `delphi_symbols.tsv`/`.json` and the Ghidra scripts; the tool installs are not included.
- **Point scripts at it with `IC2_DECOMPILE`**, the directory that holds `all_app_functions.txt`
  (for example `export IC2_DECOMPILE=~/ic2-decompile`). Reports cite `$IC2_DECOMPILE/all_app_functions.txt`, not
  machine paths. The cloud inputs bundle in [cloud continuation](cloud-continuation.md) also ships a `decompile/` folder
  and sets this variable.
- **Local copies (caches only):**
  - `~/ic2-decompile/` in WSL. ic2-conquest's `harness/decompile.py` fetches into it from Drive when it is missing. Don't
    keep it under `~/ic2-work`, where cleanups removed an earlier copy.
  - `%LOCALAPPDATA%\ReTools\` on the owner's Windows machine (`/mnt/c/Users/diego/AppData/Local/ReTools/` from WSL),
    the original working folder, which also holds the Ghidra project `ghidra_projects/IC2.gpr`.
- **History:** this guide listed the ReTools copy until the cloud-continuation rewrite of 2026-10-21 (PR #49). That
  rewrite dropped the pointer, and later sessions wrongly concluded the dump was unavailable until 2026-11-04. Keep this
  section when this guide is next condensed.

For instruction-level questions, `objdump -d -M intel` on the seed build is a cross-check, not a replacement.

For documentation/process changes check `git diff --check`, relative links and the
shared skill symlink. For scripts, run the relevant checker on its documented inputs
and record unavailable evidence. Safe syntax checks:

```bash
bash -n scripts/pending-drafts.sh
python3 scripts/tests/test_pending_drafts.py
python3 -c 'import ast, pathlib; [ast.parse(p.read_text(), filename=str(p)) for p in pathlib.Path("scripts").rglob("*.py")]'
```

Most analysis scripts require external saves, trial JSON or game files. Use
[evidence-index.md](evidence-index.md), the private restoration guide and explicit input
paths rather than hardcoded desktop paths. `scripts/ai-turn-intake-check.py` also needs
the ic2-conquest parser; pass its checkout as the second argument if not a sibling.
`scripts/sav37-native-metadata-check.py` checks committed metadata, not private native
acceptance. Do not fake Windows process checks or promote a Linux hash check as a
new native Windows result.

## Optional tools and peer communication

Claude, Codex and OpenCode agent/session tools differ. Use only capabilities actually
available, and never claim delivery without a successful messaging result. The owner
allows messages to ic2-conquest. Owner rule (2026-10-21): send newly consolidated
research directly to the main-project cloud session titled "OIMP2"
(imperial_conquest_2; `session_01AY2hoWxpgkz4qN6t6FtLKM` on that date — re-check the
session list if it is gone). Raw, unreviewed drafts are not consolidated research. Without that bridge, supply a concrete relay message.

Separate reviews are optional; [review-brief.md](review-brief.md) offers guidance.
The OpenCode reviewer agent is read-only and does not configure Codex permissions.
Legacy OpenCode review receipts used 1.18.32: the desktop's default 2.0.28 was
incompatible with that invocation. The cloud harness need not install that CLI.
Never bundle provider authentication, a Wine prefix or local settings backups.
