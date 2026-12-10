# ai-os on Ubuntu 26.04 (desktop)

The same repo runs on an Ubuntu 26.04 desktop: Ryzen 7 5800X, NVIDIA GTX 1080 on the
proprietary driver (nvidia-driver-580), two 4K monitors (DP-2, HDMI-A-1), ext4 root, GNOME kept as the fallback session.

## Setup

1. `scripts/00-bootstrap-beads-dolt.sh` - only checks: `bd` and `dolt` are not packaged; install them from their release pages.
2. `scripts/01-install-hyprland.sh` - picks the apt package list (Hyprland 0.53.3 from the Ubuntu archive).
3. `scripts/03-verify.sh`
4. `scripts/05-link-dotfiles.sh`, then `ai-os-theme catppuccin-mocha` and `ai-os-mcp claude`.
5. `ai-os-sandbox build` (podman is in the package list) if you want the agent sandbox.
6. Log out, choose **Hyprland (uwsm-managed)** in GDM. The plain **Hyprland** session also works (Hyprland adds
   `~/.local/bin` to `PATH` itself), but it skips `config/uwsm/env-hyprland`, so the Qt theme variable is not set.

## Differences from the CachyOS laptop

- **Config format**: Hyprland 0.53 reads hyprlang and the laptop's 0.57 reads only Lua, so `config/hypr` holds both:
  `hyprland.conf` + `*.conf` (0.53) beside `hyprland.lua` + `*.lua` (0.57). Each version loads only its own entry file,
  so the same linked folder works on both machines. Edit both when a key or rule changes; `scripts/03-verify.sh` runs
  `ai-os-binds-check`, which flags a bind present in only one. Scripts call `ai-os-hypr` (workspace, focus, dpms,
  exit, monitor off) instead of `hyprctl dispatch`, which picks the syntax of the running version. `ai-os-display`
  and `ai-os-theme` write their generated files in both formats. Logic that
  needs a shell (NVIDIA vars, `DOCKER_HOST`, Qt platform theme) lives in `config/uwsm/env-hyprland`.
- **Containers**: this desktop also runs a docker daemon. `DOCKER_HOST` points at the podman socket only when
  that socket exists (`systemctl --user enable --now podman.socket`); otherwise docker tools keep using docker.
- **Snapshots**: the root is ext4, so there is no snapper. `ai-os-update` takes a timeshift (rsync) snapshot of
  the system before `apt full-upgrade` and keeps the two newest. Snapshots hold the OS only, not `/home`, and live
  in `/timeshift` on the same disk, so they do not protect against disk failure. Rollback steps are in
  [updates.md](updates.md). `scripts/04-setup-snapper.sh` does not apply.
- **GPU**: GTX 1080 on `nvidia-driver-580` (`nvidia_drm.modeset=1`, the nvidia suspend/resume units enabled).
  The NVIDIA Wayland variables are set in `config/uwsm/env-hyprland`, so they apply only in the uwsm-managed
  session. Full effects (blur, shadows) are on.
  Until late November 2026 this machine had a GTX TITAN Black (Kepler) on nouveau; that path is still supported: the
  install script adds `nouveau-reclock.service` (lifts the card from boot clocks, experimental) and `ai-os-power`
  turns blur, shadows and inactive translucency off while nouveau is loaded. Kepler cards cannot use the
  proprietary driver: support ended with the 470 series.
- **Not packaged** (skipped): hyprsunset, satty (screenshots annotate with swappy), wiremix (volume click opens
  pavucontrol), bluetui (the Bluetooth pill opens blueman-manager), mise, lazydocker, walker. Install them from upstream if wanted.
- **Suspend**: hypridle never suspends a machine without a battery. Manual suspend works on the GTX 1080
  (nvidia 580): tested 2026-12-07 with the lock screen, windows and terminals intact after resume. The menu
  hides **Suspend** while nouveau is loaded, because nouveau on older cards can resume to a black screen.
- **Instant wake** (Gigabyte B550M DS3H AC): the machine woke 4 s after every suspend. The source is the ACPI
  device `GPP0` (PCI bridge `0000:00:01.1`, the NVMe slot), a known fault of B550 boards. With its wake flag off
  the machine sleeps until a key press or the RTC alarm. The fix is local to this machine, not installed by
  ai-os: `/etc/udev/rules.d/90-ai-os-gpp0-wake.rules` with
  `ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:01.1", ATTR{power/wakeup}="disabled"`.
  Check: `grep GPP0 /proc/acpi/wakeup` shows `disabled`. The keyboard still wakes the machine; the mouse does not.
- **Fast monitor replug kills clients** (Hyprland 0.53.3): an output that disappears and returns within about
  100 ms makes Hyprland close most Wayland clients (terminals, lock screen, polkit agent, portal) with
  `invalid object`. Reproduce: `hyprctl keyword monitor HDMI-A-1,disable; sleep 0.03; hyprctl reload`. A 3 s gap
  is harmless. It happened on resume because `dpms on` with the screens already on made the HDMI link drop and
  return; `ai-os-hypr dpms on` now does nothing when every screen is on. A monitor that bounces by itself can
  still trigger it; `ai-os-session restore` brings the terminals back. When the screen is locked it also kills
  hyprlock: see [Lock screen died](#lock-screen-died-all-ubuntu-machines) below.

## Lock screen died (all Ubuntu machines)

**Symptom**: after the machine sat locked with the screens off (overnight), waking it shows Hyprland's red
"lockscreen died" page instead of the password prompt, or a frozen black screen. Keys do nothing; Ctrl+Alt+Del drops
to the GDM greeter and the Hyprland session (every window) is lost.

**Cause** (moovitaws08, 2026-12-10 09:34:48): a monitor woke from DPMS off by disconnecting and reconnecting within a
few milliseconds (the Dell S2721QS does this by itself after long sleep). Hyprland 0.53.3 then drops most Wayland clients
with `invalid object` (the fast-replug bug above): polkit agent, portal, Chrome, Obsidian, Ghostty, and hyprlock. The
session stays locked in the compositor with no lock client, and nothing started hyprlock again: hypridle's
`lock_cmd` was a bare `hyprlock`. The journal shows it as a burst of lines at the same second:

```
gdm-wayland-session[...]: error in client communication (pid ...)
hyprpolkitagent[...]: wl_display#1: error 0: invalid object 28
```

**Fix** (in the repo, applies to every machine after `scripts/05-link-dotfiles.sh` links `ai-os-lock` into `~/.local/bin`):
`hypridle.conf` `lock_cmd` and the menu's **Lock** now run `scripts/ai-os-lock`, which starts hyprlock again until
hyprlock reports a real unlock (`Unlocked, exiting!`). `misc:allow_session_lock_restore = true` (`look.conf`,
`look.lua`) lets the new hyprlock take over the existing lock. It gives up after 10 quick failures in a row (e.g. a
broken hyprlock config). Each run is logged to `~/.local/state/ai-os/lock.log`. Tested 2026-12-10: `kill -9` of a
running hyprlock, a new one was up within 1 s, and the unlock worked. Windows still die from the Hyprland bug itself;
`ai-os-session restore` brings the terminals back.

Second failure mode, seen 2026-12-10 11:51: hyprlock itself got `wl_display#1: error 0: invalid object 26` while
starting during a monitor bounce. It lost the compositor connection but **did not exit**: it spun at 100% CPU for
2 h, so the restart loop, which waits for an exit, never ran and the screen showed "lockscreen app died". `ai-os-lock`
now watches hyprlock's output while it runs, and on a `wl_display#N: error` line it kills hyprlock so the loop starts
a new one. Manual fix for the same state: `pkill hyprlock` from a TTY or ssh (the loop restarts it).

**Recovery if it still happens** (the fix not linked yet, or hyprlock cannot start): do not press Ctrl+Alt+Del.
Press Ctrl+Alt+F3, log in, and run

```
hyprctl --instance 0 dispatch exec ai-os-lock   # new lock screen, then Ctrl+Alt+F2 (or F1) and type the password
# or, to unlock straight away:
pkill -USR1 hyprlock
```

Check afterwards: `grep -E '^(===|---)' ~/.local/state/ai-os/lock.log | tail` shows each restart.

**Unrelated noise in the same log**: Ubuntu's `hypridle.service` is enabled for every user (`systemctl --global`),
so it also starts in the GDM greeter, finds no config and core-dumps five times (`Could not find config in HOME...`,
crash files `/var/crash/_usr_bin_hypridle.6057*.crash`). It does no harm. To stop it:
`sudo systemctl --global disable hypridle.service` (ai-os starts its own hypridle via `ai-os-idle`).
- **Shared settings with GNOME**: `ai-os-theme` changes GTK colour scheme and theme only when run inside Hyprland,
  because gsettings are shared with the GNOME session.
- **F12 quick terminal**: Ubuntu's Ghostty 1.3.1 has no `toggle-quick-terminal` D-Bus action, and its `global:`
  keybinds fail (the GlobalShortcuts portal answers "An app id is required"). `ai-os-quickterm` tries the D-Bus action
  first and otherwise toggles a floating Ghostty on the special workspace `quickterm` at the top of the screen.
- **Pane tints in zsh**: `config/zsh/ghostty-tint.zsh` (sourced from `~/.zshrc`) gives each new Ghostty pane a random
  colour tint; `tint <name>` (red, peach, yellow, green, teal, blue, mauve, pink) sets one to group work by colour.
- **Terminal font**: Ghostty uses IosevkaTerm Nerd Font Mono. Ubuntu has no package: copy the
  `IosevkaTermNerdFontMono-*.ttf` files from the nerd-fonts `IosevkaTerm` release into `~/.local/share/fonts` and run
  `fc-cache -f`. When the font is missing, fontconfig substitutes DejaVu Sans Mono without a warning;
  `ghostty +show-face --cp=65` shows the face in use.
- **Boot and login screens**: `scripts/install-boot-look.sh [mocha|latte]` (sudo) puts Catppuccin on the GRUB menu
  and the boot splash (Plymouth; it adds `splash` to the kernel command line), and sets the GDM login screen to dark
  with the purple accent, the Catppuccin cursor, Papirus icons and Inter. It takes effect at the next boot and does
  not follow `ai-os-theme`. `scripts/install-boot-look.sh --remove` puts the stock screens back; the script header
  lists each file it writes. If the boot splash misbehaves, press `e` on the GRUB entry and delete `splash` for one boot.
- **GNOME session**: `ai-os-theme` (run inside Hyprland) also sets the GNOME wallpaper and returns GNOME Shell to its
  stock theme, which follows the colour scheme and accent. GTK theme, icons, cursor and font are shared already.
- **Cursor, icons, UI font**: `scripts/install-look.sh` installs Papirus and Inter (sudo, only if missing), then the
  Catppuccin cursors and Catppuccin-coloured Papirus folder themes into `~/.local/share/icons` (no sudo).
  `ai-os-theme` picks the cursor, icon theme and folder colour per theme.
- **Laptop-only pieces** (`ai-os-panel`, battery mode, trackpad gestures, brightness keys) do nothing here.
- **Idle compositor CPU**: the looping gradient border (`animation = borderangle, ... loop` in `look.conf`) makes
  Hyprland redraw every frame; on the laptop that was 13% vs 5% CPU idle. This machine always runs it (no battery mode),
  and under nouveau that costs more. Not yet measured here: see `docs/power.md` for the check and the fix.

## Status

Verified in a real login session (plain Hyprland session from GDM) on both 4K screens: config parses with no
errors, theme colours and wallpaper load, waybar renders with the theme CSS, the display
watcher runs and reconnects, the sandbox image builds and runs. `scripts/03-verify.sh` reports the same checks.
Monitor removal and return was tested by disabling and re-enabling an output; hyprlock locks, reaches the password
prompt and unlocks by signal and by password (2026-12-07). Not yet verified: a physical cable unplug/replug, a
login through the uwsm-managed session.

`scripts/06-manual-checks.sh` walks through these hands-on checks (lock screen, suspend/resume, config check, pull
request), asks before each one and logs the results to `~/.local/state/ai-os/manual-checks.log`.

## Per-machine idle times

`config/hypr/hypridle.conf` holds the shared defaults (dim 2.5 min, lock 5 min, screens off 5.5 min, suspend
after 15 min on battery power only). A machine that wants other times keeps a full copy at
`~/.config/ai-os/hypridle.conf` (not in git); `ai-os-idle`, started by autostart, uses it when present.
`ai-os-idle restart` applies a change, `ai-os-idle which` shows the file in use. Where Ubuntu's systemd
`hypridle.service` runs hypridle, `ai-os-idle` does nothing and that service's config applies.
