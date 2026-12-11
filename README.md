# CPUly

Minimal CPU load indicator for the GNOME Shell top bar with notification triggers.

- Shows total CPU load in percent, read from `/proc/stat`.
- Update interval 1-5 seconds, default 2.
- Triggers: a notification when load stays above a threshold for a given time (default: above 80% for 100 seconds).
- Settings: click or tap the indicator, or open the CPUly launcher in the app grid. Also available in the Extensions app and through `gsettings` with schema `org.gnome.shell.extensions.cpuly`.

Requires GNOME Shell 51 (Fedora 45).

## Install

No build step is needed. As your user, without sudo:

```
git clone https://github.com/chipmunk-sm/CPUly.git
cd CPUly
bash scripts/install.sh
```

Log out and back in, then check with `bash scripts/install.sh status`. Remove with `bash scripts/install.sh remove`.

The script packs `extension/` with `gnome-extensions`, installs it to `~/.local/share/gnome-shell/extensions/cpuly@chipmunk-sm`, adds the launcher `~/.local/share/applications/cpuly.desktop` and enables the extension. Each run writes `install-*.log` next to the script.

## Build and test

Optional, needs Docker. `bash scripts/build.sh` validates the schema in a `fedora:45` container and packs `dist/cpuly@chipmunk-sm.shell-extension.zip`. `install.sh` placed next to that zip installs it.

Headless GNOME Shell test after the build:

```
docker run --rm -v "$PWD:/src" cpuly-test dbus-run-session -- bash /src/test/run.sh
```

## License

GPL-3.0, see `LICENSE`.
