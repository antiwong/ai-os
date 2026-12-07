#!/usr/bin/env bash
# Catppuccin on the screens before the desktop (Ubuntu): GRUB menu, boot splash (Plymouth), login screen (GDM).
# System-wide, so every step uses sudo. Idempotent; prints each step. Run as your user, after scripts/install-look.sh.
#   scripts/install-boot-look.sh [mocha|latte]   default: mocha for a dark ai-os theme, latte for a light one
#   scripts/install-boot-look.sh --remove        put the stock screens back
# Takes effect at the next boot. These screens do not follow `ai-os-theme`; rerun with the other flavour to change.
#
# What it changes, and how to undo each part by hand:
# - GRUB: theme in /boot/grub/themes/, settings in /etc/default/grub.d/ai-os-look.cfg (theme, 1080p menu so the
#   text is readable on 4K, and "splash" on the kernel command line). /etc/default/grub itself is not edited.
#   Undo: delete that .cfg, run `sudo update-grub`.
# - Plymouth: theme in /usr/share/plymouth/themes/catppuccin-<flavour>, chosen with update-alternatives
#   (default.plymouth), then the initramfs is rebuilt. Undo: `sudo update-alternatives --auto default.plymouth`,
#   `sudo update-initramfs -u`.
# - GDM: /usr/share/gdm/dconf/95-ai-os-look (dark, accent colour, cursor, icons, Inter). GDM compiles that folder at
#   start; a file that does not compile stops GDM, so the file is test-compiled first and not installed on failure.
#   The cursor theme is copied to /usr/share/icons, because the gdm user cannot read your home. Undo: delete the file.
set -euo pipefail
[ "$EUID" -ne 0 ] || { echo "Run as your user, not root."; exit 1; }
command -v apt-get >/dev/null || { echo "Ubuntu only (GRUB + Plymouth + GDM). Nothing done."; exit 1; }

GRUB_COMMIT=0a37ab19f654e77129b409fed371891c01ffd0b9       # catppuccin/grub, pinned
PLYMOUTH_COMMIT=198eba2071d80e4a23b8f51a5859e8f4acf8de6c   # catppuccin/plymouth, pinned
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/ai-os"
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
GRUB_CFG=/etc/default/grub.d/ai-os-look.cfg
GDM_CFG=/usr/share/gdm/dconf/95-ai-os-look

if [ "${1:-}" = "--remove" ]; then
  echo "==> GRUB: removing $GRUB_CFG and the catppuccin themes"
  sudo rm -f "$GRUB_CFG"; sudo rm -rf /boot/grub/themes/catppuccin-*-grub-theme
  command -v update-grub >/dev/null && sudo update-grub
  echo "==> Plymouth: back to the distro default"
  for t in /usr/share/plymouth/themes/catppuccin-*/*.plymouth; do
    [ -e "$t" ] && sudo update-alternatives --remove default.plymouth "$t"
  done
  sudo rm -rf /usr/share/plymouth/themes/catppuccin-*
  sudo update-initramfs -u
  echo "==> GDM: removing $GDM_CFG and the system copies of the cursors"
  sudo rm -f "$GDM_CFG"; sudo rm -rf /usr/share/icons/catppuccin-*-cursors
  echo "Done. Stock screens return at the next boot."
  exit 0
fi

flavour="${1:-}"
if [ -z "$flavour" ]; then
  flavour=mocha; [ "$(cat "$HOME/.config/ai-os/theme/mode" 2>/dev/null)" = light ] && flavour=latte
fi
case "$flavour" in
  mocha) scheme=prefer-dark;  cursor=catppuccin-mocha-dark-cursors;  icons=Papirus-Dark ;;
  latte) scheme=prefer-light; cursor=catppuccin-latte-light-cursors; icons=Papirus-Light ;;
  *) echo "unknown flavour: $flavour (mocha | latte)" >&2; exit 1 ;;
esac
mkdir -p "$CACHE"

# fetch_repo <name> <commit>: print the folder of the unpacked pinned commit, downloading it once
fetch_repo() {
  local dir="$CACHE/$1-$2" tmp
  if [ ! -d "$dir" ]; then
    echo "==> catppuccin/$1: downloading ${2:0:7} into $CACHE" >&2
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/a.tar.gz" "https://github.com/catppuccin/$1/archive/$2.tar.gz"
    mkdir "$tmp/x"; tar -xzf "$tmp/a.tar.gz" -C "$tmp/x"
    mv "$tmp/x/$1-$2" "$dir"; rm -rf "$tmp"
  fi
  printf '%s' "$dir"
}

# 1. GRUB menu
if command -v update-grub >/dev/null && [ -d /boot/grub ]; then
  src="$(fetch_repo grub "$GRUB_COMMIT")/src/catppuccin-$flavour-grub-theme"
  [ -f "$src/theme.txt" ] || { echo "    unexpected catppuccin/grub layout" >&2; exit 1; }
  dst="/boot/grub/themes/catppuccin-$flavour-grub-theme"
  echo "==> GRUB: theme catppuccin-$flavour, settings in $GRUB_CFG"
  sudo mkdir -p /boot/grub/themes; sudo rm -rf "$dst"; sudo cp -r "$src" "$dst"
  sudo mkdir -p /etc/default/grub.d
  sudo tee "$GRUB_CFG" >/dev/null <<CFG
# Written by ai-os scripts/install-boot-look.sh. Delete this file and run update-grub to undo.
GRUB_THEME="$dst/theme.txt"
GRUB_GFXMODE="1920x1080,auto"
case " \$GRUB_CMDLINE_LINUX_DEFAULT " in *" splash "*) ;; *) GRUB_CMDLINE_LINUX_DEFAULT="\$GRUB_CMDLINE_LINUX_DEFAULT splash" ;; esac
CFG
  sudo update-grub
  sudo grub-script-check /boot/grub/grub.cfg
else
  echo "==> GRUB: not used on this machine, skipped"
fi

# 2. Boot splash
if command -v plymouth >/dev/null && command -v update-initramfs >/dev/null; then
  src="$(fetch_repo plymouth "$PLYMOUTH_COMMIT")/themes/catppuccin-$flavour"
  [ -f "$src/catppuccin-$flavour.plymouth" ] || { echo "    unexpected catppuccin/plymouth layout" >&2; exit 1; }
  dst="/usr/share/plymouth/themes/catppuccin-$flavour"
  echo "==> Plymouth: theme catppuccin-$flavour, rebuilding the initramfs"
  sudo rm -rf "$dst"; sudo cp -r "$src" "$dst"
  sudo update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth \
    "$dst/catppuccin-$flavour.plymouth" 200
  sudo update-alternatives --set default.plymouth "$dst/catppuccin-$flavour.plymouth"
  sudo update-initramfs -u
else
  echo "==> Plymouth: not installed, skipped"
fi

# 3. Login screen
if [ -d /usr/share/gdm/dconf ]; then
  echo "==> GDM: $scheme, cursor $cursor, icons $icons"
  if [ -d "$ICONS/$cursor" ]; then
    sudo rm -rf "/usr/share/icons/$cursor"; sudo cp -r "$ICONS/$cursor" "/usr/share/icons/$cursor"
  elif [ ! -d "/usr/share/icons/$cursor" ]; then
    echo "    cursor $cursor is not installed (run scripts/install-look.sh first); the login screen keeps its cursor"
    cursor=""
  fi
  tmp="$(mktemp -d)"
  {
    echo "# Written by ai-os scripts/install-boot-look.sh. Delete this file to undo."
    echo "[org/gnome/desktop/interface]"
    echo "color-scheme='$scheme'"
    echo "accent-color='purple'"
    [ -d "/usr/share/icons/$icons" ] && echo "icon-theme='$icons'"
    [ -n "$cursor" ] && { echo "cursor-theme='$cursor'"; echo "cursor-size=24"; }
    fc-list -q 'Inter' 2>/dev/null && echo "font-name='Inter 11'"
  } > "$tmp/95-ai-os-look"
  # Test-compile the real folder plus the new file: GDM does not start when this compile fails.
  mkdir "$tmp/d"; cp -L /usr/share/gdm/dconf/[0-9]* "$tmp/d/" 2>/dev/null || true; cp "$tmp/95-ai-os-look" "$tmp/d/"
  if dconf compile "$tmp/out" "$tmp/d"; then
    sudo install -m644 "$tmp/95-ai-os-look" "$GDM_CFG"
  else
    echo "    the settings did not compile; GDM left as it is" >&2
  fi
  rm -rf "$tmp"
else
  echo "==> GDM: not used on this machine, skipped"
fi
echo "Done. Reboot to see the GRUB menu, the boot splash and the login screen."
