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

# unpin from the KDE Plasma task manager, if it was pinned
qdbus=$(command -v qdbus6 || command -v qdbus || true)
if [ -n "$qdbus" ]; then
    "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
        const id = "applications:odysseus.desktop";
        for (const p of panels()) for (const w of p.widgets()) {
            if (w.type !== "org.kde.plasma.icontasks" && w.type !== "org.kde.plasma.taskmanager") continue;
            w.currentConfigGroup = ["General"];
            const v = w.readConfig("launchers", []);
            const l = (Array.isArray(v) ? v : String(v).split(",")).filter(x => x);
            if (l.includes(id)) w.writeConfig("launchers", l.filter(x => x !== id));
        }' >/dev/null 2>&1
fi

rm -f "$BIN/odysseus-app" "$BIN/odysseus-tray" "$DATA_HOME/applications/odysseus.desktop"
rm -f "$DATA_HOME/icons/hicolor/192x192/apps/odysseus.png" "$DATA_HOME/icons/hicolor/512x512/apps/odysseus.png"
command -v update-desktop-database >/dev/null && update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1

if [ "$PURGE" = 1 ]; then
    rm -rf "$CONFIG_HOME/odysseus-app" "$DATA_HOME/odysseus-app" "${XDG_CACHE_HOME:-$HOME/.cache}/odysseus-app"
fi
echo "Uninstalled."
[ "$PURGE" = 1 ] || echo "Settings and the app window's browser profile were kept (use --purge to delete them)."
