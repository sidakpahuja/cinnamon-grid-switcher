#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
destination="$HOME/.local/share/cinnamon/extensions/grid-switcher@sidak"
if [[ -d "$destination" ]]; then
  backup="$(mktemp -d "$HOME/grid-switcher-backup.XXXXXXXX")"
  cp -a "$destination/." "$backup/"
  printf 'Existing extension backed up to %s\n' "$backup"
fi
mkdir -p "$destination"
install -m644 src/metadata.json src/extension.js "$destination/"
gsettings set org.cinnamon alttab-switcher-style 'thumbnails'
printf 'Installed v1.3. Enable Grid Window Switcher in Cinnamon Extensions; restart Cinnamon if needed.\n'
