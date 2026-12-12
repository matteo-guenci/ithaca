<div align="center">

<img src="docs/logo.svg" width="180" alt="Ithaca logo: an island with a temple and an olive branch above a wave">

# Ithaca

**A desktop home for [Odysseus](https://github.com/odysseus-dev/odysseus) on Linux**

Open your self-hosted Odysseus like a native app, and start or stop it with one click<br>
from the taskbar or the system tray.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Linux](https://img.shields.io/badge/platform-Linux-informational?logo=linux&logoColor=white)
![Tested on Fedora 45 with KDE Plasma 6](https://img.shields.io/badge/tested%20on-Fedora%2045%20%C2%B7%20KDE%20Plasma%206-success?logo=kde&logoColor=white)

</div>

> [!IMPORTANT]
> **Ithaca needs Odysseus.** It does not install Odysseus or contain any of its code. It starts,
> stops and opens an Odysseus installation you already have and that works. Set Odysseus up first
> by following its [setup guide](https://github.com/odysseus-dev/odysseus/blob/main/website/setup.md).
>
> Ithaca is an independent companion project, not affiliated with the Odysseus project.

*In the Odyssey, Ithaca is home: the island Odysseus sails back to. This is its home on your desktop.*

## See it in action

<p align="center">
  <img src="docs/demo.gif" width="800"
       alt="Animation: clicking the sailboat in the tray starts Odysseus and opens it in its own window; Stop from the tray menu turns it off and both sailboats go grey">
</p>

Click the sailboat in the tray and Odysseus starts, then opens as an app in its own window. *Stop*
in the tray menu closes the window and turns Odysseus off, and the sailboats in the tray and on the
taskbar go grey again.
<sub>(An illustration drawn by [`docs/make-demo.py`](docs/make-demo.py), not a screen recording.)</sub>

<p align="center">
  <img src="docs/icons.gif" width="420"
       alt="Close-up of the taskbar launcher and the tray icon: grey while off, the tray icon blinking while Odysseus starts, both coloured while it runs, the taskbar button highlighted while the window is open, grey again after Stop">
</p>

Close-up of the two icons. Both are grey while Odysseus is off. The tray icon blinks while Odysseus
starts, both turn coloured once it runs, and the taskbar button lights up while the window is open.
*Stop* closes the window and they go grey again.
<sub>(A reconstruction with the real icon files on a KDE Plasma style panel, drawn by
[`docs/make-icons.py`](docs/make-icons.py).)</sub>

## What you get

- **An app, not a browser tab.** One click opens Odysseus in its own window, with no address bar or
  tabs and with its own icon in the taskbar. If Odysseus is off, the click starts it first and opens
  the window as soon as it is ready.
- **Its state at a glance.** A sailboat in the system tray and the launcher pinned to the taskbar are
  coloured while Odysseus runs and grey while it is off. Both update together.
- **Start and stop without a terminal.** Use the tray menu (*Open*, *Start*, *Stop*, *Restart*,
  *Show log*) or right-click the taskbar icon. Odysseus is a stack of containers (the app, SearXNG,
  ChromaDB, ntfy), so stopping it when you are not using it frees memory.
- **Optional: Aeolus, your local model on demand.** If you run a local model server, Ithaca can
  start and stop it from the tray menu (*Start Aeolus*, *Stop Aeolus*) and show whether it is loaded.
  It is never started automatically, so it only takes GPU memory when you want it. See
  [Aeolus](#aeolus-your-local-model-on-demand-optional).
- **Never two windows.** Opening Odysseus while it is already open brings the existing window to the
  front (KDE Plasma).
- **Notifications** report progress and errors: *Starting Odysseus…*, *Odysseus is ready*, or what
  went wrong and where the log is.
- **Italian or English**, following the system language.
- **Per-user and tidy.** No root is needed, everything goes under `~/.local` and `~/.config`, and
  `uninstall.sh` removes it all.

| Odysseus is… | Tray icon | Taskbar icon | Right-click on the taskbar icon |
| --- | --- | --- | --- |
| running | coloured sailboat | coloured sailboat | *Stop Odysseus* |
| off | grey sailboat | grey sailboat | *Start Odysseus* |
| starting or stopping | blinking | unchanged until done | — |

## Compatibility

| Setup | Status |
| --- | --- |
| Fedora 45 · KDE Plasma 6.8 · Podman · Chromium | **Tested**: Ithaca was developed on it |
| Other distributions with KDE Plasma 6 (Arch, openSUSE Tumbleweed, KDE neon, Debian 13, …) | Should work, not tested yet |
| KDE Plasma 5 (Debian 12, Kubuntu 22.04, …) | Should work, not tested yet |
| GNOME | Launcher and window should work; the tray needs the [AppIndicator extension](https://extensions.gnome.org/extension/615/appindicator-support/) |
| Other desktops with a StatusNotifierItem tray (Cinnamon, Xfce, …) | Should work, not tested yet |
| Docker instead of Podman | Should work, not tested yet |
| Ubuntu's Chromium (a snap) | **Not supported**, because snap browsers cannot keep a profile under `~/.local`. Use Google Chrome or Brave from their `.deb` repositories |

Ithaca needs a Linux system with **systemd**, which runs the tray icon as a user service. Tried it
on another setup? Please open an issue, whether it worked or not. It helps fill in this table.

## Requirements

1. **[Odysseus](https://github.com/odysseus-dev/odysseus), installed with its compose file and working.**
   You should be able to run `podman compose up -d` (or `docker compose up -d`) in its folder and
   open its web UI. By default Ithaca looks for it in `~/odysseus`.
2. **Podman** with `podman-compose`, or **Docker** with the compose plugin.
3. **A Chromium-family browser**: Chromium, Google Chrome or Brave. It does not need to be your main
   browser. Ithaca gives Odysseus a separate profile.
4. `curl`, `flock`, `notify-send`, and Python 3 with PyGObject (for the tray icon).

Install them with:

<details open>
<summary><b>Fedora</b></summary>

```bash
sudo dnf install curl util-linux libnotify python3-gobject podman podman-compose chromium
```
</details>

<details>
<summary><b>Debian</b></summary>

```bash
sudo apt install curl util-linux libnotify-bin python3-gi gir1.2-gdkpixbuf-2.0 podman podman-compose chromium
```
</details>

<details>
<summary><b>Ubuntu</b></summary>

```bash
sudo apt install curl util-linux libnotify-bin python3-gi gir1.2-gdkpixbuf-2.0 podman podman-compose
```

Ubuntu's Chromium is a snap, which is not supported. Install
[Google Chrome](https://www.google.com/chrome/) or [Brave](https://brave.com/linux/) from their `.deb`
repositories instead.
</details>

<details>
<summary><b>Arch Linux</b></summary>

```bash
sudo pacman -S --needed curl util-linux libnotify python-gobject gdk-pixbuf2 podman podman-compose chromium
```
</details>

<details>
<summary><b>openSUSE</b></summary>

```bash
sudo zypper install curl util-linux libnotify-tools python3-gobject typelib-1_0-GdkPixbuf-2_0 podman podman-compose chromium
```
</details>

If something is missing, `install.sh` stops and prints the matching command for your distribution.

## Install

```bash
git clone https://github.com/matteo-guenci/ithaca.git
cd ithaca
./install.sh --pin        # --pin also pins Odysseus to the KDE Plasma taskbar
```

That's it: *Odysseus* now appears in the application menu, and the sailboat appears in the tray.

| Option | Default |
| --- | --- |
| `--dir PATH` | `~/odysseus`, where your Odysseus checkout is |
| `--url URL` | `http://localhost:<APP_PORT>`, read from the checkout's `.env` (7011 if unset) |
| `--browser CMD` | first of `chromium-browser`, `chromium`, `google-chrome-stable`, `google-chrome`, `brave-browser` |
| `--pin` | pin the launcher to the KDE Plasma taskbar |
| `--no-tray` | install only the launcher, without the tray icon. The taskbar icon then does not change colour |
| `--aeolus-service UNIT` | Aeolus: your local model server, as a systemd user unit (see [Aeolus](#aeolus-your-local-model-on-demand-optional)) |
| `--aeolus-health URL` | URL that answers once that model is loaded, e.g. `http://localhost:8080/health` |
| `--no-browser-fix` | KDE Plasma: skip the browser launcher tweak described in [How it works](#how-it-works) |

Run `./install.sh` again at any time to update or change options.

## Usage

- **Application menu → Odysseus** or the taskbar icon opens Odysseus, starting it if needed. The first
  time, log in with your Odysseus account. The app window keeps its own browser profile, separate from
  your normal browsing.
- **Tray icon**: left click opens Odysseus. Right click shows *Open*, *Start*, *Stop*, *Restart* and
  *Show log*, plus *Aeolus* (your local model's state, *Start* and *Stop*) if you set it up.
- **Taskbar icon**: right click shows *Stop Odysseus* or *Start Odysseus*, depending on the state.
- **Terminal**:

  ```bash
  odysseus-app             # open (start first if needed)
  odysseus-app --start     # start the containers and wait for the web UI
  odysseus-app --stop      # close the window and stop the containers
  odysseus-app --status    # running | starting | stopped
  odysseus-app --logs      # follow the Odysseus container log
  odysseus-app --aeolus-start | --aeolus-stop | --aeolus-status   # Aeolus, if configured
  ```

*Stop*, from the tray or the taskbar, closes the Odysseus window and stops the containers. Your
chats, documents and settings stay in Odysseus's `data/` folder and volumes. *Restart* keeps the
window open. Closing the window yourself does not stop Odysseus: it keeps running in the background
until you stop it.

## Configuration

`install.sh` writes `~/.config/odysseus-app/config`, a shell file of `KEY=value` lines. Re-running
`install.sh` rewrites it. Any value can also be set as an environment variable.

| Key | Meaning | Default |
| --- | --- | --- |
| `ODYSSEUS_DIR` | Odysseus checkout (where `docker-compose.yml` is) | `~/odysseus` |
| `ODYSSEUS_URL` | URL of the web UI | `http://localhost:7011` |
| `ODYSSEUS_BROWSER` | browser command (may include arguments) | first Chromium-family browser found |
| `ODYSSEUS_ENGINE` | `podman` or `docker` | `podman` if installed |
| `ODYSSEUS_WAIT` | seconds to wait for the web UI after a start | `180` |
| `ODYSSEUS_AEOLUS_SERVICE` | Aeolus: the systemd user unit of your local model server | not set: Aeolus is not in the menu |
| `ODYSSEUS_AEOLUS_HEALTH` | URL answering once that model is loaded | not set: running for 5 s counts as ready |
| `ODYSSEUS_AEOLUS_WAIT` | seconds to wait for the model to load | `300` |
| `ODYSSEUS_PROFILE` | browser profile folder of the app window | `~/.local/share/odysseus-app/browser` |
| `ODYSSEUS_PROJECT` | compose project name | checkout folder name |
| `ODYSSEUS_SERVICE` | compose service that serves the UI | `odysseus` |

<details>
<summary><b>Files installed</b></summary>

| Where | What |
| --- | --- |
| `~/.local/bin/odysseus-app`, `~/.local/bin/odysseus-tray` | the two programs |
| `~/.local/share/applications/chrome-localhost__-Default.desktop` | the launcher, named after the app window's class |
| `~/.local/share/icons/hicolor/*/apps/odysseus.png` | the icon, copied from your Odysseus checkout |
| `~/.local/share/odysseus-app/` | the app window's browser profile, the two launcher variants and the grey icon |
| `~/.config/systemd/user/odysseus-tray.service` | the tray service, enabled at login |
| `~/.config/odysseus-app/config` | settings |
| `~/.local/share/applications/chromium-browser.desktop` (or `chromium.desktop`) | KDE Plasma only, when needed: a copy of the browser's launcher (see below) |
</details>

## Aeolus: your local model on demand (optional)

> *In the Odyssey, Aeolus, king of the winds, welcomes Odysseus and gives him a bag holding every
> wind, so that his ship can sail home to Ithaca.*

Odysseus is the sail, Ithaca is home, and **Aeolus is the wind**: the local model that drives it. In
Ithaca, Aeolus is a switch for a model server running on your own machine, whatever it is:
llama.cpp's `llama-server`, vLLM, or anything else that Odysseus can use as an OpenAI-compatible
endpoint. Ithaca does not know or care which model it serves.

**Why it exists.** Odysseus runs in a container. That keeps its agents away from your files, but it
also means Odysseus cannot start programs or use the GPU on your machine. So a fast local model runs
outside it, as a normal service, and Odysseus connects to it over HTTP. Ithaca runs outside the
container too, so it can start and stop that service for you, without giving Odysseus any access to
your account.

**How it behaves.**

- The tray menu shows *Aeolus: off*, *loading…*, *on*, or *failed, see log*, and offers *Start Aeolus*
  or *Stop Aeolus*. Its labels follow the system language (*Eolo* in Italian).
- *Start Aeolus* starts the service, waits until the model is loaded, and notifies you when it is
  ready, or tells you if it failed.
- It is **never started automatically**, not even with Odysseus. Models are big: a 35B model can
  take 15–20 GB of GPU memory, so it only runs while you want it to.
- *Stop* for Odysseus does not stop Aeolus, and the other way round.

### Setting it up

1. **Run your model server as a systemd user service**, for example
   `~/.config/systemd/user/my-model.service`:

   ```ini
   [Unit]
   Description=My local model (llama.cpp)

   [Service]
   Environment=LLAMA_API_KEY=a-long-random-key
   ExecStart=/path/to/llama-server -m /path/to/model.gguf -ngl 99 --host 0.0.0.0 --port 8082
   Restart=no
   ```

   `Restart=no` matters. If the GPU memory is taken by something else, the server fails once and the
   menu shows *failed*, instead of systemd retrying forever.

2. **Give it to Aeolus:**

   ```bash
   ./install.sh --aeolus-service my-model.service --aeolus-health http://localhost:8082/health
   ```

   The health URL lets Ithaca tell "running" from "loaded". llama.cpp's `/health` answers only once
   the model is ready. Without it, the service running for 5 seconds counts as ready.

3. **Connect Odysseus to it**, once, in *Settings*: add an OpenAI-compatible endpoint
   `http://host.docker.internal:8082/v1` with the API key.

### Keeping it private

A container cannot reach a server that listens only on `127.0.0.1`: its connections arrive at the
host on the host's network address. That is why the example uses `--host 0.0.0.0`, which also makes
the server reachable from your network. On Fedora, the default firewall zone leaves ports above 1024
open, so protect the server twice:

- **an API key** (`LLAMA_API_KEY`, or `--api-key`), without which the server refuses requests;
- **a firewall rule** that rejects the port from the network. Connections from the machine itself,
  the container's included, are not affected:

  ```bash
  sudo firewall-cmd --permanent --zone=FedoraWorkstation \
       --add-rich-rule='rule port port="8082" protocol="tcp" reject'
  sudo firewall-cmd --reload
  ```

## How it works

<details>
<summary><b>Starting and stopping</b></summary>

`odysseus-app` runs `podman-compose up -d` or `stop` (or `docker compose`) in the Odysseus checkout.
After starting, it polls the URL until any HTTP answer comes back; a redirect to the login page
counts. A lock file in `$XDG_RUNTIME_DIR` keeps two clicks from starting or stopping at the same
time.

Compose runs in its own transient systemd scope (`systemd-run --user --scope`). Rootless Podman
leaves helper processes behind after `up`: `conmon` for each container, and `rootlessport`, which
forwards the published ports. They stay in the cgroup of whoever ran `up`. The launcher runs as a
transient app unit and the tray as a service, and when either unit ends, systemd kills everything
left in it. The containers would still show as "Up", but their ports would stop answering. A
dedicated scope keeps the helpers alive as long as the containers. The lock's file descriptor is also
closed for compose, so the helpers do not keep holding the lock.
</details>

<details>
<summary><b>State</b></summary>

*Running* means the UI answers over HTTP. *Starting* means the container is up but the UI is not
answering yet. *Stopped* covers everything else. The tray checks every 5 seconds.
</details>

<details>
<summary><b>The app window and its taskbar icon</b></summary>

The window is the browser in `--app` mode with its own `--user-data-dir`. The browser gives it a
fixed class, its Wayland app_id, for example `chrome-localhost__-Default`. The launcher file is named
after that class, as the browser does for its own installed web apps, so desktops match the window
to it: it gets the Odysseus icon and groups with the pinned launcher.

**KDE Plasma 6.8** checks something else first. It compares the window's resource name, which on
Wayland is the browser's executable (`chromium-browser`), with each launcher's `StartupWMClass`.
Fedora's Chromium launcher declares that same name (other distributions may too), so every
Chromium window matched the browser's launcher, the Odysseus one included. When it finds this clash, `install.sh` writes a
per-user copy of the browser's launcher without `StartupWMClass`, marked by a comment on its first line.
Ordinary browser windows still match it by their app_id. Plasma's development branch already checks
launcher file names first, which will make this step unnecessary. Use `--no-browser-fix` to skip it.
After a browser update that changes its launcher, re-run `install.sh` to refresh the copy.
</details>

<details>
<summary><b>The taskbar icon that changes colour</b></summary>

A desktop cannot be told to change a pinned launcher's icon, but it re-reads a launcher whose file
changes. `install.sh` writes two variants of the launcher: a coloured icon with only *Stop Odysseus*,
and a grey icon with only *Start Odysseus*. When the tray sees the state change, it runs
`odysseus-app --launcher on|off`. That copies the matching variant over the launcher and refreshes
the desktop database. The copy goes through a temporary file and a rename, so the launcher never
disappears; Plasma would otherwise drop its taskbar pin.
</details>

<details>
<summary><b>The tray icon</b></summary>

`odysseus-tray` implements StatusNotifierItem and dbusmenu directly over D-Bus with PyGObject. It
needs no Qt or GTK toolkit and no extra Python packages. Its states are drawn from the Odysseus icon.
Icons are always referenced by file path, never by theme name, because Plasma caches failed icon
lookups.
</details>

<details>
<summary><b>One window only</b></summary>

On KDE Plasma, when the app window is already open, `odysseus-app` brings it to the front with a small
KWin script instead of letting the browser open a second window. It supports both the Plasma 6 and
Plasma 5 scripting APIs.
</details>

## Troubleshooting

- **The window shows the browser's icon, or opens next to the pinned icon instead of in it.** First
  reopen the window: a window that was already open before installing keeps its old icon. On KDE
  Plasma, make sure you did not install with `--no-browser-fix`. Otherwise the window's class
  differs from the launcher's name. Read the real class (on Plasma: *window menu → More actions →
  Configure special window settings*, or `xprop WM_CLASS` on X11), then report it in an issue.
- **"Odysseus did not start"**: the notification gives the log path (`~/.cache/odysseus-app/compose.log`).
  Port conflicts are a common cause. For example, Odysseus's SearXNG uses host port 8080 by default;
  change it with `SEARXNG_HOST_PORT` in Odysseus's `.env`.
- **"Odysseus is not answering"**: the containers are up but the UI is not. Run `odysseus-app --logs`.
- **No tray icon on GNOME**: install the AppIndicator extension.
- **The tray icon itself**: check `systemctl --user status odysseus-tray` and its log with
  `journalctl --user -u odysseus-tray`.

## Uninstall

```bash
./uninstall.sh           # keeps settings and the app window's browser profile
./uninstall.sh --purge   # also deletes them (you will have to log in to Odysseus again)
```

`uninstall.sh` also unpins the launcher and removes the browser launcher copy. It never touches
Odysseus itself: the checkout, containers and data stay as they are.

## Credits

All the real work is done by **[Odysseus](https://github.com/odysseus-dev/odysseus)**, the
self-hosted AI workspace by its authors, released under the AGPL-3.0 license. Ithaca only gives it a
home on the desktop. It does not redistribute any Odysseus code. The only Odysseus asset in this
repository is its sailboat icon, shown in the close-up `docs/icons.gif` (© the Odysseus authors,
AGPL-3.0). The icon your desktop uses is copied from your own Odysseus checkout when you install.

## License

[MIT](LICENSE)
