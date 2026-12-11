#!/bin/bash
set -u
DIR=$(cd "$(dirname "$0")" && pwd)
UUID=cpuly@chipmunk-sm
SCHEMA=org.gnome.shell.extensions.cpuly
EXT_DIR=$HOME/.local/share/gnome-shell/extensions/$UUID
LAUNCHER=$HOME/.local/share/applications/cpuly.desktop
LOG=$DIR/install-${1:-install}-$(date +%Y%m%d-%H%M%S).log
exec > >(tee "$LOG") 2>&1

if [ "$(id -u)" = 0 ]; then
  echo "Run as your user, without sudo"
  exit 1
fi

enable_ext() {
  gsettings set org.gnome.shell disable-user-extensions false
  local cur
  cur=$(gsettings get org.gnome.shell enabled-extensions)
  case "$cur" in
    *"'$UUID'"*) ;;
    "@as []") gsettings set org.gnome.shell enabled-extensions "['$UUID']" ;;
    *) gsettings set org.gnome.shell enabled-extensions "${cur%]}, '$UUID']" ;;
  esac
  gsettings get org.gnome.shell enabled-extensions
}

write_launcher() {
  mkdir -p "$(dirname "$LAUNCHER")"
  cat >"$LAUNCHER" <<EOF
[Desktop Entry]
Type=Application
Name=CPUly
Comment=CPU load indicator settings
Exec=gnome-extensions prefs $UUID
Icon=$EXT_DIR/cpuly.svg
Categories=Settings;
EOF
  echo "Launcher: $LAUNCHER"
}

status() {
  gnome-shell --version
  gnome-extensions info "$UUID"
  ls -l "$LAUNCHER" "$EXT_DIR/cpuly.svg"
  gsettings get org.gnome.shell enabled-extensions
  gsettings --schemadir "$EXT_DIR/schemas" list-recursively "$SCHEMA"
  journalctl --user -b -o short --no-pager | grep -iE "cpuly|$UUID" | tail -40
}

case "${1:-install}" in
  install)
    gnome-shell --version
    ZIP=$DIR/$UUID.shell-extension.zip
    if [ ! -f "$ZIP" ] && [ -f "$DIR/../extension/metadata.json" ]; then
      mkdir -p "$DIR/../dist"
      gnome-extensions pack "$DIR/../extension" --extra-source="$DIR/../data/cpuly.svg" --force --out-dir "$DIR/../dist" || exit 1
      ZIP=$DIR/../dist/$UUID.shell-extension.zip
    fi
    gnome-extensions install --force "$ZIP" || exit 1
    write_launcher
    enable_ext
    echo "Installed to $EXT_DIR"
    echo "Log out and log in again, then run: bash $0 status"
    ;;
  enable)
    enable_ext
    status
    ;;
  status)
    status
    ;;
  remove)
    gnome-extensions uninstall "$UUID"
    rm -f "$LAUNCHER"
    echo "Removed. Log out and log in again"
    ;;
  *)
    echo "Usage: bash $0 [install|enable|status|remove]"
    exit 1
    ;;
esac
echo "Log: $LOG"
