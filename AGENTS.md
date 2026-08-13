# AGENTS.md

Guide for AI agents operating this repo and the `gdrive` CLI.

## What this is

`gdrive.py` is a single-file, dependency-light Google Drive CLI built for AI
agents: token-efficient output (short keys, pointer files), structured JSON
errors, full Drive operation coverage (26 commands). It is a thin wrapper over
the official `google-api-python-client`.

## Running it

```bash
gdrive <command> [args]    # after install.sh; python3 gdrive.py works too
```

- stdout is ALWAYS JSON (one line). stderr carries human progress text.
- Success small: `{"ok":true, ...}`. Success large: `{"f":"<file>","n":N}` — read the file.
- Failure: `{"e":"<message>"}` with non-zero exit code. Never parse prose.

## Key rules for agents

1. **Auth first.** If `gdrive about` returns `{"e":"No OAuth token..."}`, the
   user must run `gdrive auth` once (browser approval). Check `auth status`
   first — it may already work via gcloud ADC (`"src":"gcloud_adc"`, app-scoped:
   only files the app creates are visible; `emptytrash` fails with a scope
   error). Desktop OAuth client (`"src":"oauth"`) unlocks full Drive +
   `emptytrash`.
2. **IDs or paths.** Every parent/folder argument accepts either a file ID or a
   path like `Reports/Q4` (`find` resolves it). Paths are relative to My Drive.
3. **Trash is the default delete.** Only use `--permanent` when the user
   explicitly wants irreversible deletion. Never run `emptytrash` casually.
4. **Never share/delete without confirmation.** `share`, `unshare`, `rm
   --permanent`, `emptytrash` change external state — confirm with the user
   first (who, which file, which role).
5. **Uploads**: `upload` keeps local mime; `import` converts to Google format
   (docx→doc, csv→sheet, pptx→slide). Downloads of Google-native files need
   `--fmt` (default pdf).
6. **Large listings** (`list --max 200`, `tree`, `search`) return pointer JSON
   `{"f": ...}` — read the file, don't echo it.
7. **mime shortcuts**: `--mime folder|doc|sheet|slide` or full mimeType string.
   `--order name` / `--order "modifiedTime desc"` (repeatable).
8. **Validation runs before auth** — a typo in `--order`/`--mime` fails fast
   with a clear message, not an auth error.

## Code layout

- `gdrive.py` — the entire CLI (argparse dispatch, auth, Drive calls).
- `install.sh` — copies to `~/.local/bin/gdrive`, prints setup steps.
- No build step, no config file beyond env vars:
  - `GDRIVE_TOKEN` — token path (default `~/.hermes/google_token.json`)
  - `GDRIVE_SECRET` — client secret path (default `~/.hermes/google_client_secret.json`)
  - `GDRIVE_OUT` — pointer output dir (default `~/.hermes/gdrive_output/`)
  - `GDRIVE_ADC` — gcloud ADC path (default `~/.config/gcloud/application_default_credentials.json`)
  - `GDRIVE_QUOTA_PROJECT` — GCP project for quota (auto-discovered if unset)

## Auth flow (for agents to diagnose)

```
gdrive auth status
  -> {"ok":true,"auth":true,"src":"oauth","email":"..."}       # full Drive
  -> {"ok":true,"auth":true,"src":"gcloud_adc","email":"..."}  # app-scoped
  -> {"ok":false,"auth":false,"m":"not authenticated"}          # needs setup
```
If `src:gcloud_adc`: only app-created files visible; `emptytrash` returns
"insufficient authentication scopes" (expected — needs `drive` scope). To
upgrade: Desktop OAuth client → `~/.hermes/google_client_secret.json` →
`gdrive auth` (prints URL; user approves; paste redirect URL back).

## Testing

```bash
python3 -c "import ast; ast.parse(open('gdrive.py').read()); print('syntax OK')"
gdrive --help                      # all 26 commands listed
gdrive list --order "bogus x"      # must fail BEFORE auth (validation first)
gdrive about                       # needs auth; live check
```

## Privacy

No personal identifiers, secrets, or hardcoded paths in source. All paths come
from env vars or `Path.home()`. OAuth token is chmod 600.
