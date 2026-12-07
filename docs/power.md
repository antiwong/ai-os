# Power tuning (2026-12-08)

A battery session on the CachyOS laptop (ThinkPad T14s Gen 4 AMD, Ryzen 7 PRO 7840U, Hyprland 0.57.2), and what
carries over to the Ubuntu desktop. Draw is read from `/sys/class/power_supply/BAT0/power_now`, 30 s averages.

## Result

| Step | Draw |
|---|---|
| Start (unplugged, light use, brightness 90%, firmware profile `balanced`) | 11.2 W |
| `power-saver` profile, brightness 50%, PCI runtime PM + ASPM `powersupersave` | 9.5 W |
| Border loop off (below) | not measured on battery yet: the readings went to 0-1.7 W with BAT0 "Not charging", so a charger state changed mid-test |

Changes that need a reboot (`amdgpu.abmlevel=3`, `pcie_aspm.policy=powersupersave` on the kernel line) were not
measured after a reboot. Measure idle, with Claude Code not running: its spinner keeps Ghostty redrawing.

## The biggest software finding: the looping border animation

Hyprland used 13% CPU while idle on battery, with blur, shadows and animations all off. It was not window content:
13% on an empty workspace too. Nearly all of it was the main thread. The cause was
`borderangle ... style = "loop"` (the slowly turning gradient border): the loop makes Hyprland redraw every frame, and
**`animations:enabled = false` does not stop it** on 0.57.2. Switching only that animation off took Hyprland from
13% to 5% CPU.

Fixed in the repo:

- `config/hypr/look.lua` (0.57+, CachyOS): `borderangle` is `enabled = on_ac`, so it runs on AC only.
- `scripts/ai-os-power` (hyprlang, 0.53, Ubuntu): battery mode also writes `animation = borderangle, 0` to
  `~/.config/ai-os/power.conf`. Not tested on a 0.53 machine.

### For the Ubuntu desktop

The Ubuntu machine has no battery, so `ai-os-power` keeps it in AC mode and `config/hypr/look.conf` runs the loop all
the time. Under nouveau the GPU sits at boot clocks (see `docs/ubuntu.md`), so a compositor that redraws every frame
costs more there than on the laptop. To check and fix it on that machine:

```sh
# Hyprland CPU over 12 s while idle (a value well above 1-3% means constant redraws)
P=$(pgrep -x Hyprland); a=$(awk '{print $14+$15}' /proc/$P/stat); sleep 12
b=$(awk '{print $14+$15}' /proc/$P/stat); echo $(( (b-a)*100/(12*$(getconf CLK_TCK)) ))%

# turn the loop off for this session and measure again
hyprctl keyword animation borderangle,0
```

If that helps, make it permanent for nouveau: add `echo "animation = borderangle, 0"` to the nouveau branch of
`write_conf` in `scripts/ai-os-power`, or set `animation = borderangle, 0` in `look.conf` everywhere (the border then
keeps its gradient but stops turning).

## System changes outside the repo (CachyOS laptop)

These are not managed by any script here. Apply them by hand on a new laptop; none applies to the Ubuntu desktop.

| Change | Where | Undo |
|---|---|---|
| PCI runtime PM `auto` for every device (Wi-Fi, NVMe, ...) | `/etc/udev/rules.d/50-pci-runtime-pm.rules`: `ACTION=="add", SUBSYSTEM=="pci", ATTR{power/control}="auto"` | delete the file |
| PCIe ASPM `powersupersave` | kernel line in `/etc/default/limine`, then `limine-update`; at runtime `/sys/module/pcie_aspm/parameters/policy` | remove the parameter; if Wi-Fi drops, try this first |
| `amdgpu.abmlevel=3` (panel power saving) | kernel line in `/etc/default/limine` | `/etc/default/limine.bak` is the file before both kernel parameters |
| Writeback every 15 s instead of 5 s | `/etc/sysctl.d/99-laptop-writeback.conf`: `vm.dirty_writeback_centisecs = 1500` | delete the file |
| power-profiles-daemon action `amdgpu_panel_power` enabled | `/var/lib/power-profiles-daemon/state.ini` (set over D-Bus `SetActionEnabled`) | no effect here: the sysfs control is refused, see below |
| powertop installed | `pacman -S powertop` | |

On Ubuntu the same udev rule and ASPM parameter (in `/etc/default/grub`, then `update-grub`) would work, but on a
desktop they save little.

**Panel power saving is still unconfirmed.** The sysfs control answers "Device or resource busy" (the cause is in
`docs/ai-os-transformation.md`, Power). `amdgpu.abmlevel=3` is a separate route via the module parameter; whether the
driver honours it while the DRM property is held is not known. After a reboot check
`cat /sys/module/amdgpu/parameters/abmlevel` (should print 3) and look for slightly lower contrast in dark scenes.

## powertop tunables: what was skipped and why

`powertop` (as root, `--csv --time=20`) listed ten settings "in need of tuning". Only the writeback interval was
applied. The rest are wrong for this machine or not about power:

- `energy_performance_preference = balance_performance`: uses *more* power than the `power` value power-profiles-daemon
  sets in power-saver mode.
- Panel power savings: refused by the driver (above).
- `snd_hda_intel power_save = 1`: already 10 s; 1 s can cause clicks.
- Autogroup off, `default_qdisc = fq`, khugepaged/KSM intervals, `dirty_ratio = 50`: not power settings, and they
  override CachyOS's own tuning in `/usr/lib/sysctl.d/70-cachyos-settings.conf`.

Its USB and PCI device tunables were already all "good" (after the udev rule). Do not run `powertop --auto-tune`: it
turns on USB autosuspend, which makes mice and keyboards lag.

## Other notes

- `powerprofilesctl` fails with `No module named 'gi'` because mise's Python comes first in `PATH`. Use
  `/usr/bin/python3 /usr/bin/powerprofilesctl` (as `ai-os-power` does) or D-Bus:
  `busctl set-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile s power-saver`.
- `! sudo ...` inside Claude Code cannot ask for a password. `pkexec sh -c '...'` works (hyprpolkitagent shows the
  prompt).
- Brightness is the largest single lever after the CPU profile: 90% to 50% was most of the drop above.
- The cachy-update tray icon (`arch-update --tray`, started from `autostart.lua`) was not running after login this
  session; it started fine by hand. Not investigated.
