# odysseus-desktop

Use a self-hosted [Odysseus](https://github.com/odysseus-dev/odysseus) on the Linux desktop like a regular app:

- **a launcher** in the application menu (and pinned to the taskbar if you want). One click opens
  Odysseus in its own window, with no address bar or tabs. If Odysseus is off, the click starts its
  containers first and waits until the web UI is ready.
- **a tray icon** next to the clock, showing at a glance whether Odysseus is running. The launcher
  in the taskbar turns grey and back in step with it. From it you can
  open, start, stop or restart Odysseus, or read its log, without a terminal.

Odysseus runs as a compose stack: the app plus SearXNG, ChromaDB and ntfy. Stopping it when you are
not using it frees memory, and after a reboot the containers stay off until you start them. This
project makes both of those a single click.

> Unofficial helper, not affiliated with the Odysseus project. It does not contain or modify any
> Odysseus code. It only starts and stops your existing installation and opens its web UI.

## What you get

| Piece | What it does |
| --- | --- |
| `odysseus-app` | Command-line launcher. Starts the stack if needed, waits for the UI, then opens it in a Chromium-family browser in `--app` mode with a dedicated profile. Also `--start`, `--stop`, `--status`, `--logs`. |
| launcher (`chrome-localhost__-Default.desktop`) | Application-menu entry *Odysseus* with the Odysseus icon. The file is named after the app window's class (see [How it works](#how-it-works)). With the tray installed, it follows Odysseus's state: coloured icon and *Stop Odysseus* while running, grey icon and *Start Odysseus* while off. Right-click actions: *Start Odysseus (without opening a window)* and *Stop Odysseus*. |
| `odysseus-tray` | Tray icon (StatusNotifierItem): coloured when running, grey when off, blinking while starting or stopping. Left click opens Odysseus, starting it first if it is off. Right click opens the menu. |
| `odysseus-tray.service` | systemd user service that starts the tray icon at login. |

Notifications report progress and errors ("Starting Odysseus…", "Odysseus is ready", failures with
the path of the log). The interface is in Italian when the system language is Italian, otherwise in
English.

## Requirements

- Linux desktop with a StatusNotifierItem tray. KDE Plasma works out of the box. On GNOME you need
  the *AppIndicator and KStatusNotifierItem Support* extension. The launcher alone works on any
  desktop.
- An Odysseus checkout set up with its compose file (`docker-compose.yml`). See the
  [Odysseus setup guide](https://github.com/odysseus-dev/odysseus/blob/main/website/setup.md).
- **Podman** with `podman-compose`, or **Docker** with the compose plugin.
- A Chromium-family browser: `chromium-browser`, `chromium`, `google-chrome` or `brave-browser`.
- `curl`, `flock` (util-linux), `notify-send` (libnotify), Python 3 with PyGObject (GLib, Gio, GdkPixbuf).

On Fedora:

```bash
sudo dnf install podman-compose chromium python3-gobject libnotify
```

## Install

```bash
git clone <this repository> odysseus-desktop
cd odysseus-desktop
./install.sh            # add --pin to also pin it to the KDE Plasma taskbar
```

Everything is installed for your user only, so no root is needed:

| Where | What |
| --- | --- |
| `~/.local/bin/odysseus-app`, `~/.local/bin/odysseus-tray` | the two programs |
| `~/.local/share/applications/chrome-localhost__-Default.desktop` | the launcher, named after the window class |
| `~/.local/share/icons/hicolor/*/apps/odysseus.png` | the icon, copied from your Odysseus checkout |
| `~/.config/systemd/user/odysseus-tray.service` | the tray service, enabled and started |
| `~/.config/odysseus-app/config` | settings |
| `~/.local/share/odysseus-app/launcher-{on,off}.desktop`, `odysseus-off.png` | with the tray: the two launcher variants (running / off) and the grey icon |
| `~/.local/share/applications/chromium-browser.desktop` | KDE Plasma only, when needed: a copy of the browser's launcher without `StartupWMClass` |

Options:

| Option | Default |
| --- | --- |
| `--dir PATH` | `~/odysseus`, where your Odysseus checkout is |
| `--url URL` | `http://localhost:<APP_PORT>`, read from the checkout's `.env` (7011 if unset) |
| `--browser CMD` | first Chromium-family browser found |
| `--no-tray` | install only the launcher |
| `--pin` | pin the launcher to the KDE Plasma task manager |
| `--no-browser-fix` | on KDE Plasma, skip the per-user copy of the browser's launcher (see [How it works](#how-it-works)) |

Running `./install.sh` again updates an existing installation.

## Usage

- **Application menu → Odysseus** or the pinned taskbar icon opens Odysseus, starting it if needed.
  The first time, log in with your Odysseus account: the app window uses its own browser profile,
  separate from your normal browsing.
- **Tray icon**: left click opens Odysseus. Right click opens the menu: Open, Start, Stop, Restart,
  Show log.
- **Terminal**:

  ```bash
  odysseus-app             # open (start first if needed)
  odysseus-app --start     # start the containers and wait for the UI
  odysseus-app --stop      # stop the containers
  odysseus-app --status    # running | starting | stopped
  odysseus-app --logs      # follow the Odysseus container log
  ```

Stopping only stops the containers. Your data stays in Odysseus's `data/` directory and its volumes.

## Configuration

`~/.config/odysseus-app/config` is a shell file of `KEY=value` lines. `install.sh` writes it, and
re-running `install.sh` rewrites it. Any value can also be set as an environment variable.

| Key | Meaning | Default |
| --- | --- | --- |
| `ODYSSEUS_DIR` | Odysseus checkout (where `docker-compose.yml` is) | `~/odysseus` |
| `ODYSSEUS_URL` | URL of the web UI | `http://localhost:7011` |
| `ODYSSEUS_BROWSER` | browser command | first Chromium-family browser found |
| `ODYSSEUS_ENGINE` | `podman` or `docker` | `podman` if installed |
| `ODYSSEUS_WAIT` | seconds to wait for the UI after a start | `180` |
| `ODYSSEUS_PROJECT` | compose project name | checkout directory name |
| `ODYSSEUS_SERVICE` | compose service that serves the UI | `odysseus` |

## How it works

- **Start and stop** call `podman-compose up -d` or `stop` (or `docker compose`) in the Odysseus
  checkout. After starting, the script polls the URL until it gets any HTTP answer (a redirect to the
  login page counts). A lock file in `$XDG_RUNTIME_DIR` keeps two clicks from starting or stopping at
  the same time.
- **Compose runs in its own transient systemd scope** (`systemd-run --user --scope`). Rootless
  Podman leaves helper processes running after `up`: `conmon` for each container and `rootlessport`,
  which forwards the published ports. They stay in the cgroup of whoever ran `up`. The launcher runs
  as a transient app unit and the tray runs as a service, and when either unit ends, systemd kills
  every process left in it. The containers would then still show as "Up", but their ports would stop
  answering. A dedicated scope keeps the helpers alive for as long as the containers run. The lock's
  file descriptor is also closed for compose, so the helpers do not keep holding the lock.
- **Status** comes from the same HTTP check plus the container list: *running* if the UI answers,
  *starting* if the container is up but the UI is not answering yet, *stopped* otherwise. The tray
  polls every 5 seconds.
- **The app window** is the browser in `--app` mode with its own `--user-data-dir`
  (`~/.local/share/odysseus-app/browser`). The browser gives that window a fixed class (its Wayland
  app_id), for example `chrome-localhost__-Default`. `install.sh` names the launcher file after that
  class, as the browser does for its own installed web apps. Desktops look up a window's app_id as a
  desktop file name first, so the window shows the Odysseus icon and groups with the pinned launcher.
  `StartupWMClass` alone is not enough on Plasma: the window also reports `chromium-browser` as its
  resource name, which matches the browser's own launcher, so the window would get the browser's
  icon. Re-running `install.sh` renames launchers from older versions and moves their taskbar pin.
- **The launcher follows the state.** A desktop cannot be told to change a pinned launcher's icon,
  but it re-reads a launcher when its file changes. `install.sh` writes two variants of the
  launcher: coloured icon with only *Stop Odysseus*, and grey icon with only *Start Odysseus*.
  Whenever the tray sees the state change, it runs `odysseus-app --launcher on|off`. That copies the
  matching variant over the launcher and refreshes the desktop database. The copy goes through a
  temporary file and a rename, so the launcher never disappears; Plasma would otherwise drop its
  taskbar pin.
- **One window only.** On KDE Plasma, opening Odysseus while its window is already open brings that
  window to the front (through a small KWin script) instead of opening a second one. This applies to
  the launcher, the tray and `odysseus-app`.
- **The browser's own launcher (KDE Plasma 6.8).** Plasma 6.8 matches a window to a launcher in this
  order: first the window's resource name against `StartupWMClass`, and only later its app_id against
  desktop file names. On Wayland the resource name is the browser's executable (`chromium-browser`).
  Fedora's and Debian's Chromium launchers declare `StartupWMClass` with that same name, so every
  Chromium window, the Odysseus one included, matches the browser's launcher. The window then shows
  the Chromium icon and does not group with the pinned Odysseus launcher. `install.sh` therefore writes
  a per-user copy of the browser's launcher without that line
  (`~/.local/share/applications/chromium-browser.desktop`, marked by a comment on its first line).
  Ordinary browser windows still match it by app_id. Plasma's development branch already checks
  desktop file names first, which will make this unnecessary. Skip it with `--no-browser-fix`; the
  copy is removed by `uninstall.sh`. After a browser update that changes its launcher, re-run
  `install.sh` to refresh the copy.
- **The tray icon** implements StatusNotifierItem and dbusmenu directly over D-Bus with PyGObject. It
  needs no Qt or GTK toolkit and no extra Python packages. Its states are drawn from the Odysseus icon
  (full colour, grey, dimmed).
- **Icons are referenced by file path**, not by theme name. This applies to the launcher,
  notifications and the tray menu. Plasma caches failed icon lookups, so a launcher that appeared
  before its themed icon could otherwise stay without one until the next login.

## Troubleshooting

- **The window shows the browser's icon instead of Odysseus's.** First reopen the window: a window
  that was already open before installing keeps its old icon. If the icon is still wrong, the window
  class differs from the launcher's file name. Read the real class (on Plasma: *Window menu → More
  actions → Configure special window settings*, or `xprop WM_CLASS` on X11). Then rename the launcher
  in `~/.local/share/applications/` to `<class>.desktop` and set its `StartupWMClass` to the same
  value. On KDE Plasma, also check that you did not install with `--no-browser-fix`.
- **"Odysseus did not start"**: the notification gives the log path (`~/.cache/odysseus-app/compose.log`).
  Port conflicts are a common cause. For example, SearXNG uses host port 8080 by default. Change it with
  `SEARXNG_HOST_PORT` in Odysseus's `.env`.
- **"Odysseus is not answering"**: the containers are up but the UI is not. Use `odysseus-app --logs`.
- **No tray icon on GNOME**: install the AppIndicator extension.
- **Tray service status**: `systemctl --user status odysseus-tray`, and
  `journalctl --user -u odysseus-tray` for its log.

## Uninstall

```bash
./uninstall.sh           # keeps settings and the app window's browser profile
./uninstall.sh --purge   # also deletes them (you will have to log in to Odysseus again)
```

Odysseus itself (the checkout, containers and data) is never touched. The copy of the browser's
launcher written on KDE Plasma is removed too.

## Credits

[Odysseus](https://github.com/odysseus-dev/odysseus) is developed by its own authors under the
AGPL-3.0 license. This repository does not redistribute Odysseus code or assets. The icon is copied
from your own Odysseus checkout at install time.
