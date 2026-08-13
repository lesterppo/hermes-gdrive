# gdrive — AI-agent-native Google Drive CLI

Token-efficient, full-operation Google Drive CLI for AI agents. Compact JSON
on stdout, full payloads on disk, structured errors. No MCP, no browser
automation, no API-key juggling — one OAuth token, 26 commands.

## Why

AI agents (and humans) need a Drive CLI that:
- emits **short-key JSON** so the model spends tokens on work, not on
  `"webViewLink": "https://..."` boilerplate
- writes **large payloads to a file** and returns a pointer `{"f": ..., "n": N}`
- returns **structured errors** `{"e": "..."}` with non-zero exit
- covers **full Drive operation**: files, folders, search, upload/import,
  download/export, move/copy/rename, trash/restore, share/permissions,
  revisions, star, paths, tree, quota

## Install

```bash
bash install.sh          # -> ~/.local/bin/gdrive
gdrive auth              # one-time OAuth (PKCE, drive scope)
gdrive about             # verify
```

Auth needs an OAuth client (one-time, ~5 min):
1. https://console.cloud.google.com/apis/credentials
   → Create Credentials → OAuth 2.0 Client ID → **Desktop app**
2. Save the downloaded JSON to `~/.hermes/google_client_secret.json`
   (or `export GDRIVE_SECRET=/path/to/client_secret_....json`)
3. `gdrive auth` prints a URL — open it, approve, paste back the redirect URL.

**No client secret?** If you have gcloud Application Default Credentials
(`~/.config/gcloud/application_default_credentials.json`), `gdrive` uses them
automatically with `drive.file` scope — full operation on files the app
creates (upload/import/export/share/trash), out of the box. Quota project is
auto-discovered (or set `GDRIVE_QUOTA_PROJECT`). `gdrive auth status` reports
`"src":"oauth"` or `"src":"gcloud_adc"` so you always know which path is live.
For full Drive (every file + emptytrash), do the OAuth client setup above.

Token is stored at `~/.hermes/google_token.json` (shared with the Hermes
google-workspace skill) and auto-refreshes. Override with `GDRIVE_TOKEN` /
`GDRIVE_SECRET` env vars. Output dir for pointers: `~/.hermes/gdrive_output/`
(override `GDRIVE_OUT`).

## Commands

| Command | What it does |
|---|---|
| `auth [setup\|status\|revoke]` | OAuth2 setup / status / revoke |
| `about` | account email + storage quota (limit/used/rem/pct) |
| `list [--folder F] [--query Q] [--mime M] [--max N] [--order ...] [--trashed]` | list files |
| `search TERMS...` | full-text search |
| `get ID` | metadata for one file |
| `find a/b/c` | resolve a path to an id (walk by name) |
| `tree [ID] --depth N` | recursive folder listing → pointer file |
| `upload FILE [--parent F] [--name N] [--mime M]` | upload (resumable >8MB) |
| `import FILE [--as doc\|sheet\|slide\|draw] [--parent F]` | upload + convert to Google format |
| `download ID [--out P] [--fmt F]` | download binary / export Google files |
| `export ID --fmt pdf\|docx\|xlsx\|csv\|pptx\|png ...` | export Google-native file |
| `mkdir NAME [--parent F]` | create folder |
| `touch NAME [--kind doc\|sheet\|slide]` | create empty Google file |
| `mv ID... --parent F` | move into folder |
| `cp ID [--parent F] [--name N]` | copy |
| `rename ID NAME` | rename |
| `rm ID... [--permanent]` | trash (default) or permanent delete |
| `restore ID...` | untrash |
| `emptytrash` | permanently empty trash |
| `share ID --email E --role R [--notify] [--message M]` | grant access |
| `share ID --type anyone --role R` | anyone-with-link |
| `unshare ID PERM` | revoke permission |
| `perms ID` | list permissions |
| `revs ID` | list revisions |
| `star ID... / unstar ID...` | toggle starred |
| `links ID [--anyone]` | shareable link |

Folders/parents accept **either an id or a path** (`--parent "Reports/Q4"`).

## Output contract

```jsonc
// success (small): compact, short keys
{"ok":true,"id":"1abc","n":"report.pdf","m":"application/pdf","sz":2048}

// success (large): pointer to file on disk
{"ok":true,"f":"/home/u/.hermes/gdrive_output/tree_root_1712345678.json","n":42}

// error: structured, non-zero exit
{"e":"Not found: Reports/Q4 (no child named 'Q4' under root)"}
```

Human progress text goes to **stderr** only — stdout is always JSON.

## Examples

```bash
gdrive about
gdrive list --folder "Reports" --max 20
gdrive search "quarterly budget" --mime sheet
gdrive find "Reports/Q4"                      # -> {"id":"..."}
gdrive tree "$FOLDER_ID" --depth 2
gdrive mkdir "Q4" --parent "$REPORTS_ID"
gdrive upload ./q4.pdf --parent "$Q4_ID"
gdrive import ./data.csv --as sheet --parent "$Q4_ID"
gdrive download "$DOC_ID" --fmt pdf --out q4.pdf
gdrive share "$Q4_ID" --email boss@corp.com --role writer --notify
gdrive rm "$TMP_ID"                            # trash
gdrive emptytrash
```

## Notes / limitations

- `--permanent` deletes are irreversible — prefer plain `rm` (trash) unless
  certain.
- Search uses `fullText contains` (matches name + indexed content).
- Import conversion happens server-side; export formats depend on the source
  type (see `export --help`).
- Shared-drive items need the file to be in a shared drive the token's owner
  has access to (`supportsAllDrives=True` is set on mutations).
