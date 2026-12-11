#!/usr/bin/env bash
# uninstall.sh — remove what install.sh installed. Odysseus itself (checkout, containers, data) is not touched.
#
#   ./uninstall.sh [--purge]
#
#   --purge   also delete the settings, the app window's browser profile (Odysseus login session) and the cache
set -uo pipefail

PURGE=0
case "${1:-}" in
    --purge) PURGE=1 ;;
    "") ;;
    -h | --help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1 (see --help)" >&2; exit 2 ;;
esac

BIN="$HOME/.local/bin"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

systemctl --user disable --now odysseus-tray.service >/dev/null 2>&1
rm -f "$CONFIG_HOME/systemd/user/odysseus-tray.service"
systemctl --user daemon-reload

# launcher files: the one named in the settings, plus any other that runs odysseus-app
ODYSSEUS_DESKTOP_ID=""
# shellcheck source=/dev/null
[ -f "$CONFIG_HOME/odysseus-app/config" ] && . "$CONFIG_HOME/odysseus-app/config"
ids=(odysseus.desktop ${ODYSSEUS_DESKTOP_ID:+"$ODYSSEUS_DESKTOP_ID"})
for f in "$DATA_HOME"/applications/chrome-*-Default.desktop "$DATA_HOME"/applications/brave-*-Default.desktop; do
    [ -f "$f" ] && grep -q "^Exec=$BIN/odysseus-app\$" "$f" && ids+=("$(basename "$f")")
done

# unpin from the KDE Plasma task manager, if it was pinned
qdbus=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || command -v qdbus-qt5 || true)
if [ -n "$qdbus" ]; then
    js_ids=$(printf '"applications:%s",' "${ids[@]}")
    "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
        const ids = [${js_ids%,}];
        for (const p of panels()) for (const w of p.widgets()) {
            if (w.type !== 'org.kde.plasma.icontasks' && w.type !== 'org.kde.plasma.taskmanager') continue;
            w.currentConfigGroup = ['General'];
            const v = w.readConfig('launchers', []);
            const l = (Array.isArray(v) ? v : String(v).split(',')).filter(x => x);
            if (l.some(x => ids.includes(x))) w.writeConfig('launchers', l.filter(x => !ids.includes(x)));
        }" >/dev/null 2>&1
fi

rm -f "$BIN/odysseus-app" "$BIN/odysseus-tray"
for id in "${ids[@]}"; do rm -f "$DATA_HOME/applications/$id"; done
# launcher variants swapped in by the tray, and the grey icon
rm -f "$DATA_HOME/odysseus-app/launcher-on.desktop" "$DATA_HOME/odysseus-app/launcher-off.desktop" \
    "$DATA_HOME/odysseus-app/odysseus-off.png"
# the browser launcher copy written by install.sh (recognised by its first line)
for f in "$DATA_HOME"/applications/*.desktop; do
    [ -f "$f" ] && head -n1 "$f" | grep -qE '^# (ithaca|odysseus-desktop):' && rm -f "$f"
done
rm -f "$DATA_HOME/icons/hicolor/192x192/apps/odysseus.png" "$DATA_HOME/icons/hicolor/512x512/apps/odysseus.png"
command -v update-desktop-database >/dev/null && update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1
if command -v kbuildsycoca6 >/dev/null; then kbuildsycoca6 >/dev/null 2>&1
elif command -v kbuildsycoca5 >/dev/null; then kbuildsycoca5 >/dev/null 2>&1; fi

if [ "$PURGE" = 1 ]; then
    rm -rf "$CONFIG_HOME/odysseus-app" "$DATA_HOME/odysseus-app" "${XDG_CACHE_HOME:-$HOME/.cache}/odysseus-app"
fi
echo "Uninstalled."
[ "$PURGE" = 1 ] || echo "Settings and the app window's browser profile were kept (use --purge to delete them)."
