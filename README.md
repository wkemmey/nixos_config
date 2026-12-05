# Whit's NixOS Config

A flake-based NixOS configuration for a keyboard-driven Wayland desktop, with per-machine settings and GPU profiles.

- **Desktop:** [niri](https://github.com/YaLTeR/niri) (scrolling tiling compositor) with the [noctalia](https://github.com/noctalia-dev/noctalia-shell) shell, launcher, and login screen
- **Terminal:** foot + fish, starship prompt, zoxide, fzf, eza, bat, yazi, helix, lazygit
- **Theming:** colors are generated from your wallpaper with [matugen](https://github.com/InioX/matugen) and applied to the shell, terminal, GTK apps, VS Code, helix, Firefox (Pywalfox), and more
- **Extras:** development environments (devenv templates), NordVPN over WireGuard, Steam and gaming tools, virtual machines, printing/scanning, dictation, and an Obsidian vault backup
- **Hardware profiles:** AMD, Intel, Nvidia, Nvidia + Intel laptop (PRIME), and VM guest

Application settings are kept as ordinary files in [`dotfiles/`](dotfiles/) and symlinked into your home directory, so you can edit a config file and see the change right away without a rebuild. Nix installs the software; the dotfiles configure it.

Tool descriptions are in [readme_shell.md](readme_shell.md). AI coding agents should read [AGENTS.md](AGENTS.md).

## Layout

| path | what is in it |
| --- | --- |
| `flake.nix` | inputs and the list of machines |
| `hosts/<hostname>/` | one machine: `variables.nix` (your settings), `hardware.nix`, `default.nix`, `host-packages.nix` |
| `profiles/` | GPU/hardware profiles (`amd`, `intel`, `nvidia`, `nvidia-laptop`, `vm`) |
| `modules/core/` | system configuration (boot, network, services, packages, ...) |
| `modules/drivers/` | GPU and VM guest drivers |
| `modules/home/` | home-manager configuration and custom scripts |
| `dotfiles/` | application config, linked into `~` by [dotbot](https://github.com/anishathalye/dotbot) |
| `templates/` | development environment templates (Python, Ruby, Rails, Rust) |

## Installation

`install.sh` automates the manual steps below: it asks for the hostname, username, timezone, GPU profile, and which optional features to enable, then creates `hosts/<hostname>/` (generating the hardware config), registers the host in `flake.nix`, and builds and switches. Run it on an already-installed NixOS system, from the repo root:

```bash
git clone https://github.com/wkemmey/nixos_config ~/nixos_config
cd ~/nixos_config
./install.sh
```

The installer sets up only the machine-specific files; it does not replace the author's personal values (see [Things to change when you fork this](#things-to-change-when-you-fork-this)). To do the same thing by hand instead, follow the steps below.

### Manual installation

1. Install NixOS (flakes enabled) and log in as your user. Enable flakes temporarily if needed: `export NIX_CONFIG="experimental-features = nix-command flakes"`.
2. Clone the repo to `~/nixos_config`. The directory name matters: it is set by `nixosConfigDir` in `variables.nix`, and the `nxcd` shortcut assumes `~/nixos_config`.

   ```bash
   nix-shell -p git
   git clone https://github.com/wkemmey/nixos_config ~/nixos_config
   cd ~/nixos_config
   ```

3. Create your host by copying an existing one and regenerating the hardware file:

   ```bash
   cp -r hosts/whit2020 hosts/<hostname>
   sudo nixos-generate-config --show-hardware-config > hosts/<hostname>/hardware.nix
   ```

4. Edit `hosts/<hostname>/variables.nix` (see [Settings](#settings)). Also review `hosts/<hostname>/default.nix`, which has kernel parameters specific to the original machine.
5. Add the host to `flake.nix`, choosing a profile that matches your GPU (`amd`, `intel`, `nvidia`, `nvidia-laptop`, `vm`):

   ```nix
   <hostname> = mkHost {
     hostname = "<hostname>";
     profile = "amd";
     username = "<your username>";
   };
   ```

6. Replace the author's personal values (listed in [Things to change when you fork this](#things-to-change-when-you-fork-this)).
7. Make the new files visible to the flake, then build and switch:

   ```bash
   git add .
   sudo nixos-rebuild switch --flake .#<hostname>
   ```

8. Reboot. If the display or login looks wrong, pick the previous generation from the boot menu.

## First-boot setup

- **GitHub:** run `gh auth login` (HTTPS, browser login). Git uses it as its credential helper.
- **Git identity:** edit `dotfiles/.config/git/config` (name and email).
- **Monitors:** edit the `output` blocks at the top of `dotfiles/.config/niri/config.kdl`; find names with `niri msg outputs`.
- **Wallpapers:** set `wallpaperDirectory` in `variables.nix` to a folder containing subfolders named by resolution (for example `3840x2160/`), and set `monitorResolution` to match. Without it, wallpapers are read from `~/nixos_config/wallpapers/`.
- **Firefox theming (Pywalfox):** install the [Pywalfox extension](https://addons.mozilla.org/firefox/addon/pywalfox/), then click its toolbar icon and choose "Fetch Pywal colors". Firefox re-themes automatically whenever the wallpaper changes.
- **Dropbox, 1Password, Slack:** sign in from the app. Dropbox runs as a user service; the 1Password system integration is enabled.

## Daily use

Fish abbreviations (they expand when you press space or enter):

| abbreviation | command |
| --- | --- |
| `nxr` | rebuild and switch (run from the repo directory) |
| `nxu` | update flake inputs (then run `nxr` to apply) |
| `nxg` | delete all old generations and garbage collect |
| `nxcd` | `cd ~/nixos_config` |

Be careful with `nxg`: it removes every older generation, so you cannot roll back afterwards. Run it only after you have rebooted into the current generation and confirmed it works.

Press `Mod+Shift+/` for the keybinding cheat sheet. `Mod` is the Super key, and Caps Lock is also mapped to Super. Keybindings are in `dotfiles/.config/niri/config.kdl`. A few to start with: `Mod+Space` launcher, `Mod+T` terminal, `Mod+I/J/K/L` move focus (up/left/down/right), `Mod+O` overview, `Mod+Z` lock, `Mod+V` voice dictation (press to start, press again to type the text).

Other git abbreviations (`gc`, `gp`, `gpl`, `gs`, ...) are in `dotfiles/.config/fish/config.fish`.

Rollback: choose an older generation in the boot menu, or run `sudo nixos-rebuild switch --rollback`.

## Settings

Per-machine settings are in `hosts/<hostname>/variables.nix`; run `nxr` after changing them.

| setting | meaning |
| --- | --- |
| `nixosConfigDir` | directory name of this repo under your home folder |
| `userFullName` | full name shown on the account |
| `timeZone`, `consoleKeyMap`, `stateVersion` | system basics; never change `stateVersion` after installing |
| `monitorResolution`, `wallpaperDirectory` | wallpaper selection |
| `intelID`, `nvidiaID` | PCI bus IDs, only for the `nvidia-laptop` profile (`lspci \| grep VGA`) |
| `obsidianVaultDir` | path to an Obsidian vault to back up to GitHub every 30 minutes; `""` disables it |
| `enableVPN`, `vpnConfigDirectory` | NordVPN over WireGuard; see [VPN](#vpn) |
| `enablePrint` | printing and scanning |
| `enableGamingSupport` | Steam, Heroic, Lutris, gamescope, controller support |
| `enableSyncthing`, `enableNFS` | file sync, NFS server |
| `enableVirtualisation` | Docker, libvirt, virt-manager |
| `enablePrintMaintenance` | weekly print-head test page (the printer is hardcoded; see below) |

Other changes:

- **Packages:** system-wide in `modules/core/packages.nix`, one machine in `hosts/<hostname>/host-packages.nix`, user-only in `modules/home/`.
- **Application config:** edit the file under `dotfiles/.config/`. To manage a new file, add it under `dotfiles/` and add a line to `dotfiles/install.conf.yaml`, then run `sudo systemctl restart dotbot-link`.
- **Colors:** pick a theme or wallpaper in noctalia; the matugen templates are in `dotfiles/.config/matugen/templates/`. Generated outputs (for example `schemes/current.json`, GTK `colors.css`) change with the wallpaper, so expect modified files in `git status`.
- **Web apps:** add an icon to `modules/home/webapp-icons/` and an entry in `modules/home/webapp.nix`.

## Things to change when you fork this

These contain the author's personal values:

- `modules/core/login.nix`: `passwordless-sync-users` (username) and keyboard layout
- `dotfiles/.config/git/config`: git name and email
- `dotfiles/.config/niri/config.kdl`: monitor outputs
- `dotfiles/.config/matugen/config.toml`: the Obsidian theme output path (`~/obsidian/whit/`)
- `modules/home/webapp.nix` and `modules/home/scripts/open-apps.nix`: which web apps and applications you use
- `modules/core/print-test.nix`: printer name and address (only used when `enablePrintMaintenance = true`)
- `hosts/whit2020/hardware.nix`: not needed for your machine; delete the host or leave it unused

## Optional features

### VPN

With `enableVPN = true`, put your NordLynx private key in `nordlynx.key` (the key only, nothing else) inside the directory named by `vpnConfigDirectory`, and keep that directory out of this repository. Then:

```bash
sudo vpn on us        # connect to the best server in a country
sudo vpn on           # reconnect to the last country
sudo vpn status
sudo vpn verify       # check handshake, DNS, and IPv6 leaks
sudo vpn off
```

A boot service connects automatically to your current country.

### Printing and scanning

With `enablePrint = true`, network printers are discovered automatically. Add one at `http://localhost:631` (Administration, Add Printer) or with `lpinfo -v` and `lpadmin`. Scan with `scanimage -L` or the Simple Scan app.

### Syncthing

With `enableSyncthing = true`, the web UI is at `http://localhost:8384`.

### Virtual machines and Docker

With `enableVirtualisation = true` you get Docker (with `lazydocker`) and KVM/QEMU with virt-manager, including UEFI and TPM emulation. Put ISOs in `/var/lib/libvirt/isos/`. Useful commands: `virsh list --all`, `virsh start <vm>`, `docker ps`.

### Obsidian vault backup

Set `obsidianVaultDir` to a vault that is already a git repository with a GitHub remote (and `gh auth login` done). A timer commits and pushes changes every 30 minutes. Enable this on only one machine per vault.

### Voice dictation

`Mod+V` records speech, transcribes it locally with whisper.cpp, and types the text into the focused window (and presses Enter); `Mod+Ctrl+V` does the same without Enter. The speech model is downloaded when you build.

## Development environments

[`templates/`](templates/) has [devenv](https://devenv.sh) setups for Python, Ruby, Rails (with PostgreSQL and Redis), and Rust, including linters and pre-commit hooks. To use one in a project:

```bash
cd my-project
cp ~/nixos_config/templates/rust/devenv.nix ~/nixos_config/templates/rust/.envrc .
direnv allow          # builds the environment; it activates whenever you cd into the folder
```

## Troubleshooting

- **Build fails with "path does not exist":** a new file is not tracked by git yet; run `git add <file>`.
- **Build succeeds but something looks wrong:** roll back as described above.
- **A dotfile change did not apply:** check that it is listed in `dotfiles/install.conf.yaml`, then run `sudo systemctl restart dotbot-link`.
- **niri config error:** run `niri validate` (KDL comments start with `//`).
- **Git push asks for a password:** run `gh auth login` again, and check `git config --list | grep credential`.

## Resources

- [NixOS manual](https://nixos.org/manual/nixos/stable/)
- [Home Manager manual](https://nix-community.github.io/home-manager/)
- [niri documentation](https://github.com/YaLTeR/niri/wiki)

## Credits

This configuration descends from [ZaneyOS](https://github.com/Zaney1/ZaneyOS) by Zaney and [Black Don's NixOS config](https://github.com/BlackDon/nixos-config). Thank you to both authors for the foundation. The license is MIT (see [LICENSE](LICENSE)).
