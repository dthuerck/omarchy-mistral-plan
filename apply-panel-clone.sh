#!/bin/bash
# Re-apply the dthuerck.agents panel patches after re-cloning omarchy.agents.
#
# Why: `omarchy plugin clone omarchy.agents` copies the plugin but not its
# cross-plugin relative imports (Panel.qml imports ../panels/elsewhen/Model.js
# and ../panels/tailscale), so the clone fails to load until those are copied
# too, and the local patches (API credit title, hover tooltip) are gone.
#
# Usage, after a fresh `omarchy plugin clone omarchy.agents`:
#   bash ~/.config/omarchy/plugins/dthuerck.mistral-plan/apply-panel-clone.sh
#   omarchy restart shell
set -euo pipefail

PLUGINS="$HOME/.config/omarchy/plugins"
CLONE="$PLUGINS/dthuerck.agents"
FORK="$PLUGINS/dthuerck.mistral-plan"
SRC=/usr/share/omarchy/shell/plugins

[[ -d $CLONE ]] || { echo "no clone at $CLONE - run: omarchy plugin clone omarchy.agents"; exit 1; }

# 1. Cross-plugin imports the clone needs (upstream clone does not copy these).
mkdir -p "$PLUGINS/panels/elsewhen"
cp "$SRC/panels/elsewhen/Model.js" "$PLUGINS/panels/elsewhen/Model.js"
rm -rf "$PLUGINS/panels/tailscale"
cp -a "$SRC/panels/tailscale" "$PLUGINS/panels/tailscale"
# Keep the copy import-only: a manifest here would be discovered as a plugin.
rm -f "$PLUGINS/panels/tailscale/manifest.json" "$PLUGINS/panels/tailscale/README.md"

# 2. Local patches: "API credit" title + hover tooltip with EUR usage.
cd "$CLONE"
patch -p1 --forward < "$FORK/agents-panel.patch"

echo "panel clone patched - now run: omarchy restart shell"
