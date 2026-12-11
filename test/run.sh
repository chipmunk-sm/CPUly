#!/bin/bash
set -u
UUID=cpuly@chipmunk-sm
mkdir -p /run/dbus
dbus-daemon --system --fork
python3 -m dbusmock --system --template logind >/dev/null 2>&1 &
sleep 2
OUT=/src/dist/test
mkdir -p "$OUT"
export XDG_RUNTIME_DIR=/tmp/xdg
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

eval_js() {
  gdbus call --session --dest org.gnome.Shell --object-path /org/gnome/Shell --method org.gnome.Shell.Eval "$1"
}

gnome-extensions install --force "/src/dist/$UUID.shell-extension.zip"
gsettings set org.gnome.shell disable-user-extensions false
mkdir -p "$HOME/.local/share/gnome-shell/extensions"
cp -r /src/test/unsafe@test "$HOME/.local/share/gnome-shell/extensions/"
gsettings set org.gnome.shell enabled-extensions "['unsafe@test', '$UUID']"
SCHEMADIR=$HOME/.local/share/gnome-shell/extensions/$UUID/schemas
gsettings --schemadir "$SCHEMADIR" set org.gnome.shell.extensions.cpuly interval 1
gsettings --schemadir "$SCHEMADIR" set org.gnome.shell.extensions.cpuly triggers "[(5, 3, 'test trigger fired')]"

gnome-shell --headless --virtual-monitor 1280x800 >"$OUT/shell.log" 2>&1 &
SHELL_PID=$!
for _ in $(seq 30); do
  eval_js 'true' 2>/dev/null | grep -q "true" && break
  sleep 1
done

echo "== extension info"
gnome-extensions info "$UUID"

echo "== label idle"
sleep 3
eval_js "Main.panel.statusArea['$UUID']._label.text"

echo "== load"
LOAD_PIDS=()
for _ in $(seq "$(nproc)"); do timeout 10 sh -c 'while :; do :; done' & LOAD_PIDS+=($!); done
sleep 7
eval_js "Main.panel.statusArea['$UUID']._label.text"
eval_js "JSON.stringify(Main.messageTray.getSources().flatMap(s => s.notifications.filter(n => n.title === 'CPU load').map(n => [n.title, n.body])))"
wait "${LOAD_PIDS[@]}" 2>/dev/null

echo "== interval change"
EXT="Main.extensionManager.lookup('$UUID').stateObj"
eval_js "$EXT._settings.set_uint('interval', 5); $EXT._settings.get_uint('interval')"
sleep 1
eval_js "imports.gi.GLib.main_context_default().find_source_by_id($EXT._timer) ? 'timer ok' : 'no timer'"
eval_js "const l = Main.panel.statusArea['$UUID']._label; l.text = 'x'; 'reset'"
sleep 2
eval_js "Main.panel.statusArea['$UUID']._label.text"
sleep 4
eval_js "Main.panel.statusArea['$UUID']._label.text"

echo "== prefs"
gnome-extensions prefs "$UUID" &
sleep 6
gdbus call --session --dest org.gnome.Shell.Screenshot --object-path /org/gnome/Shell/Screenshot \
  --method org.gnome.Shell.Screenshot.Screenshot false false "$OUT/prefs.png"

echo "== disable"
gnome-extensions disable "$UUID"
sleep 1
eval_js "String(Main.panel.statusArea['$UUID'])"

echo "== shell errors"
grep -iE "error|warning|cpuly" "$OUT/shell.log" | grep -v -iE "dbus|xdg-desktop|portal|libinput|udev|pipewire" | head -40
kill "$SHELL_PID"
