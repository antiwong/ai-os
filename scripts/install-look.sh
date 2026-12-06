#!/usr/bin/env bash
# Desktop look: Catppuccin cursors, Papirus icons with Catppuccin folder colours, Inter UI font.
# Idempotent; prints each step. Run as your user: only the package step uses sudo, and only when something is missing.
#   scripts/install-look.sh          packages (sudo if needed) + user-level parts
#   scripts/install-look.sh --user   user-level parts only (no sudo); lists missing packages
# Then run `ai-os-theme <theme>` to apply.
#
# Where things go, and why:
# - Papirus and Inter come from the distro (apt/pacman), so they get updates. Papirus lives in /usr/share/icons.
# - Cursors (catppuccin/cursors release zips, xcursor + hyprcursor) go to ~/.local/share/icons: no sudo needed.
# - Folder colours: upstream papirus-folders recolours by rewriting symlinks inside the system Papirus folder, which
#   needs sudo and is undone by every package upgrade. Instead this builds small overlay themes in
#   ~/.local/share/icons (e.g. Papirus-Dark-cat-mocha-mauve) holding only the Catppuccin folder icons and inheriting
#   the rest from Papirus. No sudo, survives upgrades, and each ai-os theme can use its own folder colour.
set -euo pipefail
[ "$EUID" -ne 0 ] || { echo "Run as your user, not root."; exit 1; }
USER_ONLY=0; [ "${1:-}" = "--user" ] && USER_ONLY=1

ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/ai-os"
CURSORS_VERSION=v2.0.0
FOLDERS_COMMIT=f83671d17ea67e335b34f8028a7e6d78bca735d7   # catppuccin/papirus-folders, pinned
# Cursors and folder colours the ai-os themes use (see the case block in scripts/ai-os-theme).
CURSORS=(catppuccin-mocha-dark-cursors catppuccin-latte-light-cursors)
# overlay name|base theme|catppuccin colour
OVERLAYS=(
  "Papirus-Dark-cat-mocha-mauve|Papirus-Dark|cat-mocha-mauve"     # catppuccin-mocha
  "Papirus-Light-cat-latte-mauve|Papirus-Light|cat-latte-mauve"   # catppuccin-latte
  "Papirus-Dark-cat-mocha-peach|Papirus-Dark|cat-mocha-peach"     # gruvbox-dark
  "Papirus-Dark-cat-mocha-blue|Papirus-Dark|cat-mocha-blue"       # tokyo-night
)
mkdir -p "$ICONS" "$CACHE"

# 1. Packages
if command -v pacman >/dev/null; then
  PKGS=(papirus-icon-theme inter-font unzip)
  missing=(); for p in "${PKGS[@]}"; do pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p"); done
  install=(sudo pacman -S --needed)
else
  PKGS=(papirus-icon-theme fonts-inter unzip)
  missing=(); for p in "${PKGS[@]}"; do dpkg -s "$p" >/dev/null 2>&1 || missing+=("$p"); done
  install=(sudo apt-get install -y)
fi
if [ "${#missing[@]}" -eq 0 ]; then
  echo "==> packages: all installed (${PKGS[*]})"
elif [ "$USER_ONLY" = 1 ]; then
  echo "==> packages missing (skipped, --user): ${missing[*]}"
  echo "    run: scripts/install-look.sh   (or: ${install[*]} ${missing[*]})"
else
  echo "==> packages: ${install[*]} ${missing[*]}"
  "${install[@]}" "${missing[@]}"
fi

# 2. Cursors (user-level)
for name in "${CURSORS[@]}"; do
  if [ -f "$ICONS/$name/index.theme" ] && [ -d "$ICONS/$name/hyprcursors" ]; then
    echo "==> cursor $name: already in $ICONS"; continue
  fi
  command -v unzip >/dev/null || { echo "==> cursor $name: skipped, unzip is not installed"; continue; }
  echo "==> cursor $name: downloading $CURSORS_VERSION into $ICONS"
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/c.zip" "https://github.com/catppuccin/cursors/releases/download/$CURSORS_VERSION/$name.zip"
  mkdir "$tmp/x"; unzip -q "$tmp/c.zip" -d "$tmp/x"
  [ -f "$tmp/x/$name/index.theme" ] || { echo "    unexpected archive layout, skipped" >&2; rm -rf "$tmp"; continue; }
  rm -rf "${ICONS:?}/$name"; mv "$tmp/x/$name" "$ICONS/$name"; rm -rf "$tmp"
done

# 3. Catppuccin folder colours as overlay themes (user-level)
src="$CACHE/papirus-folders-$FOLDERS_COMMIT"
if [ ! -d "$src/src" ]; then
  echo "==> catppuccin/papirus-folders: downloading ${FOLDERS_COMMIT:0:7} into $CACHE"
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/pf.tar.gz" "https://github.com/catppuccin/papirus-folders/archive/$FOLDERS_COMMIT.tar.gz"
  mkdir "$tmp/x"; tar -xzf "$tmp/pf.tar.gz" -C "$tmp/x"
  rm -rf "$src"; mv "$tmp/x/papirus-folders-$FOLDERS_COMMIT" "$src"; rm -rf "$tmp"
fi
SIZES=(22x22 24x24 32x32 48x48 64x64)
for entry in "${OVERLAYS[@]}"; do
  IFS='|' read -r name base color <<<"$entry"
  out="$ICONS/$name"
  echo "==> icons $name: Catppuccin $color folders over $base"
  rm -rf "${out:?}"; mkdir -p "$out"
  {
    echo "[Icon Theme]"
    echo "Name=$name"
    echo "Comment=Catppuccin $color folders over $base (built by ai-os scripts/install-look.sh)"
    echo "Inherits=$base,Papirus,hicolor"
    echo "Directories=$(printf '%s/places,' "${SIZES[@]}" | sed 's/,$//')"
    for s in "${SIZES[@]}"; do
      echo; echo "[$s/places]"; echo "Context=Places"; echo "Size=${s%x*}"
      if [ "$s" = 64x64 ]; then echo "MinSize=64"; echo "MaxSize=512"; echo "Type=Scalable"; else echo "Type=Fixed"; fi
    done
  } > "$out/index.theme"
  for s in "${SIZES[@]}"; do
    d="$out/$s/places"; mkdir -p "$d"
    for f in "$src/src/$s/places/folder-$color"{-*,}.svg "$src/src/$s/places/user-$color"{-*,}.svg; do
      [ -e "$f" ] || [ -L "$f" ] || continue
      cp -P "$f" "$d/"
      # Same rule as upstream papirus-folders: a coloured file (not a symlink) becomes the plain name.
      [ -L "$f" ] || ln -sf "${f##*/}" "$d/$(basename "${f/-$color/}")"
    done
    # Papirus also has plain-named aliases (symlinks to another plain name, e.g. folder-download -> folder-downloads).
    # Those resolve inside the Papirus folder to its default colour, so repeat any that point at an icon we now have.
    pdir=/usr/share/icons/Papirus/$s/places
    [ -d "$pdir" ] || continue
    for _ in 1 2 3; do
      for l in "$pdir"/*.svg; do
        [ -L "$l" ] || continue
        n="${l##*/}"; t="$(readlink "$l")"
        if [ ! -L "$d/$n" ] && [ "$t" = "${t##*/}" ] && [ -e "$d/$t" ]; then ln -s "$t" "$d/$n"; fi
      done
    done
  done
  [ -d /usr/share/icons/Papirus ] || echo "    note: Papirus is not installed yet; re-run after installing it to add its folder aliases"
done
echo "==> done. Apply with: ai-os-theme \$(ai-os-theme current)"
