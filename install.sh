#!/usr/bin/env bash
# Install gdrive CLI. Usage: bash install.sh [--user]
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gdrive.py"
TARGET="${1:-$HOME/.local/bin/gdrive}"

if [[ "$TARGET" == "--user" ]]; then
  TARGET="$HOME/.local/bin/gdrive"
fi

mkdir -p "$(dirname "$TARGET")"
cp "$SRC" "$TARGET"
chmod +x "$TARGET"
echo "installed: $TARGET"

# Optional: symlink to Hermes script dir for skills that reference it
if [[ -d "$HOME/.hermes/scripts" && ! -e "$HOME/.hermes/scripts/gdrive/gdrive.py" ]]; then
  mkdir -p "$HOME/.hermes/scripts/gdrive"
  cp "$SRC" "$HOME/.hermes/scripts/gdrive/gdrive.py"
  echo "also installed: $HOME/.hermes/scripts/gdrive/gdrive.py"
fi

echo ""
echo "Next steps:"
echo "  1. Create an OAuth client (5 min): https://console.cloud.google.com/apis/credentials"
echo "     -> Create Credentials -> OAuth 2.0 Client ID -> Desktop app"
echo "  2. Save the JSON as:  ~/.hermes/google_client_secret.json"
echo "     (or set GDRIVE_SECRET=/path/to/client_secret_....json)"
echo "  3. Authorize:  gdrive auth"
echo "  4. Verify:     gdrive about"
