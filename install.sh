#!/usr/bin/env bash
# install.sh — install odysseus-app (launcher) and odysseus-tray (tray icon) for the current user.
# No root needed: everything goes under ~/.local and ~/.config. Safe to run again to update.
#
#   ./install.sh [--dir PATH] [--url URL] [--browser CMD] [--no-tray] [--pin] [--no-browser-fix]
#
#   --dir PATH     the Odysseus checkout (default: ~/odysseus)
#   --url URL      where the Odysseus web UI answers (default: http://localhost:<APP_PORT from .env, or 7011>)
#   --browser CMD  Chromium-family browser to use (default: first of chromium-browser, chromium,
#                  google-chrome-stable, google-chrome, brave-browser)
#   --no-tray      install only the launcher, not the tray icon
#   --pin          also pin the launcher to the KDE Plasma task manager
#   --no-browser-fix  on KDE Plasma, do not write the per-user copy of the browser's launcher that
#                  lets the Odysseus window get its own taskbar icon (see README, "How it works")
#   --aeolus-service UNIT  Aeolus: an optional local model server (systemd user unit) that the tray
#                  menu can start and stop (see README, "Aeolus")
#   --aeolus-health URL    URL that answers once that model is loaded
#                  (both are kept from the existing settings when not given again)
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"

DIR="$HOME/odysseus"
URL=""
BROWSER=""
TRAY=1
PIN=0
FIX_BROWSER=1
AEOLUS_SERVICE="" AEOLUS_HEALTH=""
while [ $# -gt 0 ]; do
    case "$1" in
        --dir) DIR=$(realpath "$2"); shift 2 ;;
        --url) URL="${2%/}"; shift 2 ;;
        --browser) BROWSER="$2"; shift 2 ;;
        --no-tray) TRAY=0; shift ;;
        --pin) PIN=1; shift ;;
        --no-browser-fix) FIX_BROWSER=0; shift ;;
        --aeolus-service) AEOLUS_SERVICE="$2"; shift 2 ;;
        --aeolus-health) AEOLUS_HEALTH="$2"; shift 2 ;;
        -h | --help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $1 (see --help)" >&2; exit 2 ;;
    esac
done

BIN="$HOME/.local/bin"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
APPS="$DATA_HOME/applications"
ICONS="$DATA_HOME/icons/hicolor"
UNITS="$CONFIG_HOME/systemd/user"
CONF="$CONFIG_HOME/odysseus-app/config"

die() { echo "install.sh: $*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
sycoca() { if have kbuildsycoca6; then kbuildsycoca6 >/dev/null 2>&1; elif have kbuildsycoca5; then kbuildsycoca5 >/dev/null 2>&1; fi; true; }

# ---------------------------------------------------------------- checks
[ -f "$DIR/docker-compose.yml" ] || die "no docker-compose.yml in $DIR — point --dir to your Odysseus checkout"
for s in 192 512; do
    [ -f "$DIR/static/icons/icon-$s.png" ] || die "icon not found: $DIR/static/icons/icon-$s.png"
done

missing=()
for c in curl flock notify-send python3; do have "$c" || missing+=("$c"); done
if have podman; then
    have podman-compose || podman compose version >/dev/null 2>&1 || missing+=("podman-compose")
elif have docker; then
    docker compose version >/dev/null 2>&1 || missing+=("docker compose plugin")
else
    missing+=("podman (or docker)")
fi
if [ -z "$BROWSER" ]; then
    for b in chromium-browser chromium google-chrome-stable google-chrome brave-browser; do
        # snap browsers cannot keep a profile under ~/.local (snap confinement): skip them
        have "$b" && [[ "$(readlink -f "$(command -v "$b")")" != /snap/* ]] && { BROWSER="$b"; break; }
    done
fi
read -ra bwords <<<"$BROWSER"
if [ -z "$BROWSER" ] || ! have "${bwords[0]}"; then
    missing+=("a Chromium-family browser: Chromium, Google Chrome or Brave (not the snap version)")
elif [[ "$(readlink -f "$(command -v "${bwords[0]}")")" == /snap/* ]]; then
    die "$BROWSER is a snap: snap browsers cannot use a profile under ~/.local. Install Google Chrome or Brave from their .deb repositories (or Chromium from another source) and pass it with --browser"
fi
if [ "$TRAY" = 1 ] && ! python3 -c 'import gi; gi.require_version("GdkPixbuf", "2.0"); from gi.repository import Gio, GLib, GdkPixbuf' 2>/dev/null; then
    missing+=("PyGObject with the GdkPixbuf typelib")
fi
if [ ${#missing[@]} -gt 0 ]; then
    echo "install.sh: missing: ${missing[*]}" >&2
    # one command that installs everything needed, for the common distributions
    distro=$( . /etc/os-release 2>/dev/null; echo "${ID:-} ${ID_LIKE:-}")
    case " $distro " in
        *" fedora "* | *" rhel "*)
            hint="sudo dnf install curl util-linux libnotify python3-gobject podman podman-compose chromium" ;;
        *" ubuntu "*)
            hint="sudo apt install curl util-linux libnotify-bin python3-gi gir1.2-gdkpixbuf-2.0 podman podman-compose
  (browser: Ubuntu's Chromium is a snap, which is not supported; install Google Chrome or Brave from their .deb repositories)" ;;
        *" debian "*)
            hint="sudo apt install curl util-linux libnotify-bin python3-gi gir1.2-gdkpixbuf-2.0 podman podman-compose chromium" ;;
        *" arch "*)
            hint="sudo pacman -S --needed curl util-linux libnotify python-gobject gdk-pixbuf2 podman podman-compose chromium" ;;
        *" opensuse"* | *" suse "*)
            hint="sudo zypper install curl util-linux libnotify-tools python3-gobject typelib-1_0-GdkPixbuf-2_0 podman podman-compose chromium" ;;
        *) hint="" ;;
    esac
    [ -n "$hint" ] && echo "On this system, this installs everything needed:
  $hint" >&2
    exit 1
fi

# ---------------------------------------------------------------- settings
if [ -z "$URL" ]; then
    port=$(sed -n "s/^[[:space:]]*APP_PORT[[:space:]]*=[[:space:]]*[\"']\{0,1\}\([0-9]\{1,5\}\).*/\1/p" \
        "$DIR/.env" 2>/dev/null | tail -n1)
    URL="http://localhost:${port:-7011}"
fi

# The browser names an --app window "<prefix>-<host>_<path, / -> _>-<profile>" (Wayland app_id / X11 class).
# The launcher file is named after it, as the browser does for its own installed web apps: desktops look
# a window's app_id up as a desktop file name first. StartupWMClass alone is not enough on Plasma: the
# window also reports "chromium-browser" as its resource name, which matches the browser's own launcher
# (StartupWMClass=Chromium-browser), so the window got the browser's icon.
host=$(sed -E 's#^[a-zA-Z]+://([^/:]+).*#\1#' <<<"$URL")
path=$(sed -E 's#^[a-zA-Z]+://[^/]*##' <<<"$URL/")
case "$(basename "${bwords[0]}")" in brave*) prefix=brave ;; *) prefix=chrome ;; esac
WMCLASS="$prefix-${host}_${path//\//_}-Default"
DESKTOP_ID="$WMCLASS.desktop"

mkdir -p "$(dirname "$CONF")"
# Aeolus (optional local model server): keep what the settings already say unless given again
# (ODYSSEUS_MODEL_* is the name the same settings had in development builds)
if [ -f "$CONF" ]; then
    old=$(bash -c '. "$1" 2>/dev/null
        printf "%s\n%s\n" "${ODYSSEUS_AEOLUS_SERVICE:-${ODYSSEUS_MODEL_SERVICE:-}}" "${ODYSSEUS_AEOLUS_HEALTH:-${ODYSSEUS_MODEL_HEALTH:-}}"' _ "$CONF")
    { read -r old_service; read -r old_health; } <<<"$old" || true
    AEOLUS_SERVICE=${AEOLUS_SERVICE:-$old_service}; AEOLUS_HEALTH=${AEOLUS_HEALTH:-$old_health}
fi
{
    echo "# odysseus-app settings (written by install.sh; edit freely, re-running install.sh rewrites it)"
    printf 'ODYSSEUS_DIR=%q\n' "$DIR"
    printf 'ODYSSEUS_URL=%q\n' "$URL"
    printf 'ODYSSEUS_BROWSER=%q\n' "$BROWSER"
    printf 'ODYSSEUS_DESKTOP_ID=%q   # launcher file name (matches the window class)\n' "$DESKTOP_ID"
    echo "# ODYSSEUS_ENGINE=podman   # or docker (default: podman if installed)"
    echo "# ODYSSEUS_WAIT=180        # seconds to wait for the web UI after a start"
    echo "# Aeolus: optional local model server that the tray menu can start/stop (never automatic)"
    if [ -n "$AEOLUS_SERVICE" ]; then
        printf 'ODYSSEUS_AEOLUS_SERVICE=%q\n' "$AEOLUS_SERVICE"
        [ -n "$AEOLUS_HEALTH" ] && printf 'ODYSSEUS_AEOLUS_HEALTH=%q\n' "$AEOLUS_HEALTH"
    else
        echo "# ODYSSEUS_AEOLUS_SERVICE=my-model.service"
        echo "# ODYSSEUS_AEOLUS_HEALTH=http://localhost:8080/health"
    fi
} >"$CONF"

# ---------------------------------------------------------------- files
install -Dm755 bin/odysseus-app "$BIN/odysseus-app"
for s in 192 512; do
    install -Dm644 "$DIR/static/icons/icon-$s.png" "$ICONS/${s}x${s}/apps/odysseus.png"
done
mkdir -p "$APPS"
# Icon by absolute path, not by theme name: Plasma caches failed icon lookups, so a launcher that
# appeared before its themed icon could stay without one until the next login.
ICON="$ICONS/512x512/apps/odysseus.png"
render() {   # render <keep-action|all> <icon>: the launcher, with only one right-click action if asked
    sed -e "s#@BIN@#$BIN#g" -e "s#@WMCLASS@#$WMCLASS#g" -e "s#@ICON@#$2#g" share/odysseus.desktop.in |
        awk -v keep="$1" 'keep == "all" { print; next }
            /^\[Desktop Action / { skip = ($0 != "[Desktop Action " keep "]") }
            /^Actions=/ { print "Actions=" keep ";"; next }
            !skip'
}
render all "$ICON" >"$APPS/$DESKTOP_ID"

# With the tray, the launcher follows Odysseus's state: the tray swaps in one of these two variants
# whenever it changes (coloured icon + "Stop" while running, grey icon + "Start" while off).
# Desktops re-read a launcher when its file changes, so the taskbar icon greys out in step with the tray.
LAUNCHER_DIR="$DATA_HOME/odysseus-app"
if [ "$TRAY" = 1 ]; then
    mkdir -p "$LAUNCHER_DIR"
    python3 - "$ICON" "$LAUNCHER_DIR/odysseus-off.png" <<'PY'
import sys
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf, GLib
pb = GdkPixbuf.Pixbuf.new_from_file(sys.argv[1])
if not pb.get_has_alpha():
    pb = pb.add_alpha(False, 0, 0, 0)
pb.saturate_and_pixelate(pb, 0.0, False)                       # grey
w, h, rs = pb.get_width(), pb.get_height(), pb.get_rowstride()
px = bytearray(pb.get_pixels())
for i in range(3, len(px), 4):                                  # faded, like the tray's "off" icon
    px[i] = px[i] * 55 // 100
GdkPixbuf.Pixbuf.new_from_bytes(GLib.Bytes.new(bytes(px)), GdkPixbuf.Colorspace.RGB, True, 8, w, h, rs) \
    .savev(sys.argv[2], "png", [], [])
PY
    render stop "$ICON" >"$LAUNCHER_DIR/launcher-on.desktop"
    render start "$LAUNCHER_DIR/odysseus-off.png" >"$LAUNCHER_DIR/launcher-off.desktop"
else
    rm -f "$LAUNCHER_DIR/launcher-on.desktop" "$LAUNCHER_DIR/launcher-off.desktop" "$LAUNCHER_DIR/odysseus-off.png"
fi
# Launchers left by earlier versions (or for another URL): replaced, also in the taskbar. They are
# deleted only after the taskbar pin has moved, because Plasma drops pins whose file disappears.
OLD_IDS=(odysseus.desktop)
OLD_FILES=()
for f in "$APPS"/chrome-*-Default.desktop "$APPS"/brave-*-Default.desktop "$APPS/odysseus.desktop"; do
    [ -f "$f" ] && [ "$(basename "$f")" != "$DESKTOP_ID" ] && grep -q "^Exec=$BIN/odysseus-app\$" "$f" || continue
    OLD_IDS+=("$(basename "$f")")
    OLD_FILES+=("$f")
done
# Browser launcher (KDE Plasma 6.8). Plasma matches a window's resource name (on Wayland: the name of
# the process's executable, e.g. "chromium-browser") against StartupWMClass *before* it matches the
# window's app_id against desktop file names. When the browser's own launcher declares
# StartupWMClass=<its executable> (Fedora's and Debian's Chromium do), that match wins for every
# browser window, the Odysseus app window included: it gets the browser's icon and does not group
# with the Odysseus launcher. A per-user copy of the browser's launcher without StartupWMClass fixes
# it; ordinary browser windows still match that launcher by app_id. (Plasma's development branch
# checks desktop file names first, which will make this unnecessary.)
BROWSER_FIX=""
if [ "$FIX_BROWSER" = 1 ] && [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]]; then
    bcmd=$(basename "${bwords[0]}")
    breal=$(basename "$(readlink -f "$(command -v "${bwords[0]}")")")
    IFS=: read -ra data_dirs <<<"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
    for d in "${data_dirs[@]}"; do
        for f in "$d"/applications/*.desktop; do
            [ -f "$f" ] || continue
            wm=$(sed -n 's/^StartupWMClass=//p' "$f" | head -n1 | tr '[:upper:]' '[:lower:]')
            [ -n "$wm" ] && { [ "$wm" = "${bcmd,,}" ] || [ "$wm" = "${breal,,}" ]; } || continue
            grep -qE "^Exec=(.*[ /])?$bcmd( |$)" "$f" || continue
            target="$APPS/$(basename "$f")"
            # a copy of the user's own making is left alone
            if [ -e "$target" ] && ! grep -qE '^# (ithaca|odysseus-desktop):' "$target"; then continue; fi
            { echo "# ithaca: copy of $f without StartupWMClass, so that the Odysseus app"
              echo "# window gets its own taskbar icon on KDE Plasma. Removed by uninstall.sh."
              grep -v '^StartupWMClass=' "$f"; } >"$target"
            BROWSER_FIX="$target"
            break 2
        done
    done
fi
have update-desktop-database && update-desktop-database "$APPS" >/dev/null 2>&1 || true
have gtk-update-icon-cache && gtk-update-icon-cache -q -t "$ICONS" >/dev/null 2>&1 || true
sycoca                         # KDE's desktop database (no-op elsewhere)

if [ "$TRAY" = 1 ]; then
    install -Dm755 bin/odysseus-tray "$BIN/odysseus-tray"
    install -Dm644 systemd/odysseus-tray.service "$UNITS/odysseus-tray.service"
    systemctl --user daemon-reload
    systemctl --user enable odysseus-tray.service >/dev/null 2>&1
    systemctl --user restart odysseus-tray.service
fi

# ---------------------------------------------------------------- taskbar (KDE Plasma)
# Pin the launcher (--pin), and in any case swap a pin of an older launcher name for the current one.
qdbus=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || command -v qdbus-qt5 || true)
[ "$PIN" = 0 ] || [ -n "$qdbus" ] || die "--pin needs qdbus6 (KDE Plasma)"
if [ -n "$qdbus" ] && "$qdbus" org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; then
    old_js=$(printf '"applications:%s",' "${OLD_IDS[@]}")
    "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
        const id = 'applications:$DESKTOP_ID', old = [${old_js%,}], pin = $PIN;
        for (const p of panels()) for (const w of p.widgets()) {
            if (w.type !== 'org.kde.plasma.icontasks' && w.type !== 'org.kde.plasma.taskmanager') continue;
            w.currentConfigGroup = ['General'];
            const v = w.readConfig('launchers', []);
            const l = (Array.isArray(v) ? v : String(v).split(',')).filter(x => x);
            let n = l.map(x => old.includes(x) ? id : x).filter((x, i, a) => a.indexOf(x) === i);
            if (pin && !n.includes(id)) n.push(id);
            if (n.join(',') !== l.join(',')) w.writeConfig('launchers', n);
        }" >/dev/null
fi
if [ ${#OLD_FILES[@]} -gt 0 ]; then
    rm -f "${OLD_FILES[@]}"
    have update-desktop-database && update-desktop-database "$APPS" >/dev/null 2>&1 || true
    sycoca
fi

echo "Installed."
echo "  launcher : $APPS/$DESKTOP_ID (app menu → Odysseus)"
if [ "$TRAY" = 1 ]; then
    echo "  commands : $BIN/odysseus-app, $BIN/odysseus-tray"
else
    echo "  command  : $BIN/odysseus-app"
fi
echo "  settings : $CONF"
echo "  Odysseus : $DIR → $URL (browser: $BROWSER, window class: $WMCLASS)"
[ "$TRAY" = 1 ] && echo "  tray     : systemd user service odysseus-tray (starts at login)"
[ -n "$BROWSER_FIX" ] && echo "  browser  : $BROWSER_FIX (copy without StartupWMClass, see README)"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "Note: $BIN is not in your PATH; the launcher and tray work anyway." ;; esac
