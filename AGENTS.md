# AGENTS.md

Instructions for AI coding agents working in this repository. For the user-facing overview see [README.md](README.md); code style rules are in [STYLE_GUIDE.md](STYLE_GUIDE.md).

## What this repo is

A flake-based NixOS configuration (nixos 26.05, home-manager release-26.05, `x86_64-linux` only) for a personal desktop setup:

- **Compositor:** niri (Wayland), with xwayland-satellite for X11 apps
- **Shell/bar/launcher/lock:** noctalia (flake input), greeter is noctalia-greeter
- **Terminal/shell:** foot + fish, starship prompt, zoxide, direnv/devenv
- **Editor/tools:** helix, yazi, lazygit, opencode, VS Code
- **Theming:** noctalia triggers matugen, which generates colors for many apps (see "Theming")
- The `unstable` input (nixpkgs-unstable) is used selectively (e.g. `unstable.opencode` in `modules/core/packages.nix`)

The git remote is `github:wkemmey/nixos_config` (public); the working copy lives at `~/nixos_config` and the path matters (see `nixosConfigDir`).

## Ground rules for agents

- **Edit files, do not apply the system.** Validate with a build; do not run `sudo nixos-rebuild switch`, `nxr`, `nxg`, or `nix-collect-garbage` unless the user explicitly asks. Switching changes the live system; garbage collection removes rollback generations.
- **Flakes only see git-tracked files.** After creating a new file, run `git add -N <file>` (or `git add`), otherwise evaluation fails with "path does not exist".
- **Do not commit or push** unless asked.
- **Never commit secrets.** The VPN key lives outside the repo (`vpnConfigDirectory` in `variables.nix`); `gem.key` is gitignored. `variables.nix` is public.
- **Never change `stateVersion`** in a host's `variables.nix`.
- **Do not hand-edit generated files** (see "Generated files").
- Do not create markdown files to document changes unless asked.
- The user's interactive shell is fish, but agent/terminal tools may run bash. The fish abbreviations (`nxr`, `nxu`, `gp`, ...) only exist in interactive fish, so use the full commands.

## Repository map

```
flake.nix                 inputs + mkHost helper + host list
profiles/<profile>/       hardware profile entry points (amd, intel, nvidia, nvidia-laptop, vm)
hosts/<hostname>/         per-machine: default.nix, hardware.nix, host-packages.nix, variables.nix
modules/core/             NixOS system modules (all imported via modules/core/default.nix)
modules/drivers/          GPU / VM driver modules with enable options
modules/home/             home-manager modules (imported via modules/core/user.nix)
modules/home/scripts/     custom shell scripts built with writeShellScriptBin
dotfiles/                 user config files, symlinked into ~ by dotbot (see "Dotfiles")
templates/                devenv templates (python, rails, ruby, rust) copied into new projects
install.sh                interactive installer (STALE, see "Known stale or unfinished items")
STYLE_GUIDE.md            Nix style rules
readme_shell.md           reference list of installed CLI/TUI tools
todo.md                   the user's scratch notes
```

Hosts defined in `flake.nix`:

| host | profile | status |
| --- | --- | --- |
| `whit2020` | `amd` | exists, current machine (AMD Ryzen, ext4, NTFS data drives) |
| `whit2023` | `nvidia` | declared in `flake.nix` but `hosts/whit2023/` does not exist yet (planned: Intel 12th gen i7 + RTX 3080 desktop) |

Because `whit2023` is declared without a directory, `nix flake check` (which evaluates every host) fails until that host is created. Build a specific host instead (see "Validation").

## How a configuration is assembled

```
flake.nix (mkHost) -> profiles/<profile>/default.nix
    imports: hosts/<host>/, modules/drivers/, modules/core/
    sets:    which drivers.* / vm.* options are enabled
modules/core/user.nix -> home-manager.users.<username> imports modules/home/
```

`mkHost` passes these `specialArgs` to every module: `inputs`, `host` (hostname string), `profile`, `username`.

## Per-host settings: `hosts/<host>/variables.nix`

A plain attrset imported directly by modules (`import ../../hosts/${host}/variables.nix`). There is no options layer for these; a typo in a name fails or silently falls back. Variables in use:

| variable | used by | notes |
| --- | --- | --- |
| `nixosConfigDir` | dotbot.nix | repo directory name under `$HOME` (default `nixos_config`) |
| `userFullName` | user.nix | account description |
| `monitorResolution` | dotbot.nix | selects the wallpaper subfolder (e.g. `3840x2160`) |
| `wallpaperDirectory` | dotbot.nix | wallpaper root; falls back to `<repo>/wallpapers` if missing or `""` |
| `vpnConfigDirectory` | vpn.nix | directory holding `nordlynx.key` (outside the repo) |
| `intelID`, `nvidiaID` | profiles/nvidia-laptop | PCI bus IDs for PRIME; only for hybrid laptops |
| `timeZone`, `consoleKeyMap`, `stateVersion` | system.nix | `stateVersion` never changes after install |
| `defaultShell` | nothing | defined but currently unused (shell is hardcoded to fish in user.nix) |
| `obsidianVaultDir` | obsidian.nix | absolute path; `""` disables the 30-minute git backup timer |
| `enableVPN` | vpn.nix | NordVPN over WireGuard (`sudo vpn on <country>`) |
| `enableNFS` | nfs.nix | NFS server |
| `enablePrint` | printing.nix | CUPS, avahi, scanning |
| `enablePrintMaintenance` | print-test.nix | weekly test page to an Epson ET-4850 (printer name/URI hardcoded in the module) |
| `enableGamingSupport` | gaming.nix | steam, heroic, lutris, gamescope, controllers |
| `enableSyncthing` | syncthing.nix | |
| `enableVirtualisation` | virtualisation.nix | docker, libvirt, virt-manager |

Some modules read optional variables with `variables.x or default`; others require the variable to exist. When adding a variable, add it to every host's `variables.nix` (or use `or` with a default).

For new settings, prefer a real module option (`lib.mkOption` / `lib.mkEnableOption`) set from the host or profile, as the driver modules do, over another direct `import ... variables.nix` in a module.

## Drivers and profiles

`modules/drivers/` defines options, all default `false`:

- `drivers.amdgpu.enable`, `drivers.intel.enable`, `drivers.nvidia.enable`
- `drivers.nvidia.open` (default `true`; set `false` only for Pascal/GTX 10xx or older GPUs). Driver branch is `nvidiaPackages.stable`.
- `drivers.nvidia-prime.{enable,intelBusID,nvidiaBusID}` (bus IDs have no defaults; the nvidia-laptop profile sets them from `variables.nix`)
- `vm.guest-services.enable`

A profile enables only what it needs; do not add `enable = false` lines for the others. `modules/core/packages.nix` picks `btop-cuda`, `btop-rocm`, or plain `btop` from the enabled driver option. Common GPU settings (`hardware.graphics`, 32-bit libs, firmware) are in `modules/core/hardware.nix`. The kernel is `linuxPackages_zen` (`modules/core/boot.nix`); check that nvidia driver changes build against it.

## Dotfiles (dotbot)

The user manages application config as plain files in `dotfiles/`, **not** through home-manager options. This is intentional; keep it that way. Nix installs the packages, dotfiles configure them.

- `dotfiles/install.conf.yaml` lists the symlinks (`~/.config/foo: .config/foo`).
- `modules/core/dotbot.nix` runs dotbot as the user via the systemd unit `dotbot-link` (before the greeter starts). It passes `WALLPAPER_ROOT` and `MONITOR_RESOLUTION` for the wallpaper links under `~/.cache/wallpaper`.
- Because they are symlinks into the repo, edits to a linked file take effect immediately without a rebuild (niri reloads its config automatically; validate with `niri validate`).
- To **add a new dotfile**: put it under `dotfiles/` and add a line to `install.conf.yaml`. To (re)apply links: `sudo systemctl restart dotbot-link`.
- dotbot runs with `clean: ['~']`, which removes dead symlinks in `$HOME`.
- Home-manager is used sparingly: `direnv`, `virt-manager`, VS Code extensions (`vscode.nix`), OBS, the web app desktop entries (`webapp.nix`, Chrome `--app` windows), yazi plugins, the scripts, and a `matugen` activation step. Home-manager's `backupFileExtension` is `backup`.
- Git config is a dotfile (`dotfiles/.config/git/config`), as are fish, foot, niri, helix, yazi, lazygit, starship, btop, bat, cava, and others. Fish abbreviations live in `dotfiles/.config/fish/config.fish`.
- Packages that dotfiles depend on are listed under "packages for dotfiles-managed configs" in `modules/core/packages.nix`.

## Theming

1. noctalia (config: `dotfiles/.config/noctalia/config.toml`, wallpapers from `~/.cache/wallpaper`) runs `dotfiles/.config/matugen/colors-hook.sh` through its `[hooks] colors_changed` setting. It also writes `schemes/current.json` from a user template (`dotfiles/.config/noctalia/templates/colors_for_matugen.json`).
2. The hook runs `matugen json ~/.config/matugen/schemes/current.json -m <dark|light>` using `dotfiles/.config/matugen/config.toml`.
3. Templates in `dotfiles/.config/matugen/templates/` produce colors for: foot, fuzzel, niri (`~/.config/niri/matugen.kdl`), VS Code (merged into `settings.json` by `merge-vscode-colors.sh`), fastfetch, pywalfox (Firefox), GTK 3/4, helix, Obsidian, and a Slack theme string. A reload hook runs `niri msg action load-config-file`.
4. `modules/home/default.nix` creates a placeholder `matugen.kdl` on activation so niri does not break on a fresh install.

### Generated files

`~/.config/matugen` is a symlink to the repo, and some outputs are symlinked into the repo as well, so these tracked files change whenever the wallpaper or theme changes. **Edit the templates, not the outputs:**

- `dotfiles/.config/matugen/{schemes/current.json,vscode-colors.json,slack-theme.txt}`
- `dotfiles/.config/gtk-3.0/colors.css`, `dotfiles/.config/gtk-4.0/colors.css`
- `dotfiles/.config/fastfetch/config.jsonc` (generated from `matugen/templates/fastfetch.jsonc`)
- `hosts/<host>/hardware.nix` (generated by `nixos-generate-config`; leave as is, except the manually added mounts noted in the file)

The Obsidian output path in `matugen/config.toml` is hardcoded to `~/obsidian/whit/`.

## Core modules (modules/core)

| file | purpose |
| --- | --- |
| `boot.nix` | systemd-boot (20 generations), zen kernel, plymouth, v4l2loopback |
| `dotbot.nix` | dotfile linking (above) |
| `fonts.nix` | fonts (JetBrains Mono as monospace default, nerd fonts, emoji) |
| `gaming.nix`, `syncthing.nix`, `virtualisation.nix`, `nfs.nix`, `printing.nix` | gated by `variables.nix` flags |
| `hardware.nix` | graphics, firmware, bluetooth |
| `login.nix` | noctalia-greeter; `passwordless-sync-users` is hardcoded to `whit` and the keyboard layout to `us` |
| `network.nix` | NetworkManager, firewall (`checkReversePath = "loose"` for WireGuard, Dropbox ports) |
| `niri.nix` | enables niri, portal config |
| `obsidian.nix` | vault git backup timer |
| `packages.nix` | system packages and `programs.*` (git, firefox, starship, localsend, 1password) |
| `print-test.nix` | weekly print-head maintenance (needs `print-test-page.ps`) |
| `security.nix` | polkit rule: members of `users` can reboot/power off without a password |
| `services.nix` | pipewire, gnome-keyring, udisks, xdg portals, user services (xwayland-satellite, udiskie, dropbox) |
| `system.nix` | nix settings (flakes, caches incl. devenv.cachix.org), locale, timezone, stateVersion |
| `thunar.nix` | Thunar and plugins |
| `user.nix` | the user account, fish as login shell, home-manager wiring |
| `vpn.nix` | the `vpn` command and boot service (NordLynx over WireGuard; must run as root) |

## Custom scripts

`modules/home/scripts/*.nix` are functions `{ pkgs }: pkgs.writeShellScriptBin "<name>" ''...''`, imported in `modules/home/scripts/default.nix` and added to `home.packages`. Current scripts: `emopicker` (fuzzel emoji picker, bound to `Mod+Ctrl+E`), `dictate` (whisper-cpp push-to-talk, `Mod+V`), `open-apps` (opens a set of apps on the first empty workspace, `Mod+A`), `cheatsheet` (fuzzel list of keybinds, `Mod+Shift+/`). The cheatsheet text is hand-written; update it when changing keybinds in `dotfiles/.config/niri/config.kdl`. Use Nix store paths (`${pkgs.foo}/bin/foo`) inside scripts.

## Conventions

- Follow [STYLE_GUIDE.md](STYLE_GUIDE.md): lowercase comments (except `TODO`), semicolons between sentences in one comment, single-line function parameter lists. `nixfmt` is installed and some files (for example `packages.nix`, `scripts/default.nix`) have been formatted with multi-line parameters, which conflicts with the guide; do not reformat whole files when making small edits, and ask the user before bulk reformatting.
- Prefer `lib.mkIf` / `lib.mkEnableOption` with a `lib.` prefix over `with lib;`; do not list unused arguments (`pkgs`, `lib`) in a module's parameters.
- Package entries in `packages.nix` carry a short comment saying what uses them (for example `# ... (used by yazi)`); keep this up to date, and remove the package and its comment together.
- Per-host extras go in `hosts/<host>/host-packages.nix` or `hosts/<host>/default.nix` (for example the kernel parameters in `whit2020`).
- Keep generated or machine-specific paths out of modules; read them from `variables.nix`.

## Validation

There is no test suite; a successful evaluation or build is the check.

```bash
# fast: evaluate the host and list what would be built
nix build --dry-run .#nixosConfigurations.whit2020.config.system.build.toplevel 2>&1 | tail -20

# full build without activating (creates ./result, which is gitignored)
nixos-rebuild build --flake .#whit2020

# inspect a value
nix eval --json .#nixosConfigurations.whit2020.config.drivers.nvidia.open

# niri config syntax (KDL uses // for comments)
niri validate
```

To check a hypothetical profile, use `extendModules` in `nix eval` with `lib.mkForce` for conflicting options (for example forcing `drivers.amdgpu.enable = false` when testing nvidia on `whit2020`). Terminal output wraps at about 80 columns and is easy to misread; pipe through `tail` or `grep`.

User-run commands (fish abbreviations in `dotfiles/.config/fish/config.fish`): `nxr` rebuild and switch, `nxu` update flake inputs (does not rebuild), `nxg` delete all old generations and garbage collect (only after the current generation has been booted successfully, since it removes rollback), `nxcd` cd to the repo. Rollback: pick an older generation at boot, or `sudo nixos-rebuild switch --rollback`.

## Common tasks

- **Add a system package:** `modules/core/packages.nix` (all hosts) or `hosts/<host>/host-packages.nix` (one host), with a comment.
- **Add a user package:** `home.packages` in a `modules/home/` module.
- **Add a keybind:** `binds { }` in `dotfiles/.config/niri/config.kdl` (there are no per-host niri overrides), then update `cheatsheet.nix`.
- **Change monitors:** `output` blocks at the top of `dotfiles/.config/niri/config.kdl` (find names with `niri msg outputs`).
- **Add a web app:** add an icon to `modules/home/webapp-icons/` and an entry in `modules/home/webapp.nix`.
- **Add a feature flag:** add the variable to `variables.nix`, then gate the module with `lib.mkIf`.
- **Add a host:** create `hosts/<name>/` (copy `whit2020`, regenerate `hardware.nix` with `nixos-generate-config --show-hardware-config`, adjust `variables.nix` and the kernel parameters), add it to `flake.nix` with `mkHost`, then `git add` the new files.
- **Add a dev template:** `templates/<lang>/` holds `devenv.nix` and `.envrc`, copied by hand into a project.
- **Update inputs:** `nix flake update` (then build before switching).

## Known stale or unfinished items

Do not treat these as the source of truth; ask the user before relying on them.

- `install.sh` is out of date: it writes Hyprland host files and a `variables.nix` with options that no longer exist (`gitUsername`, `extraMonitorSettings`, `enableAiCodeEditors`, and others) and omits ones that are required. Host setup is currently manual (see "Common tasks"). The user plans to rewrite it.
- `todo.md` is a personal scratch file, partly stale.
- `LICENSE` and `LICENSE.md` are both from the upstream ZaneyOS project; the repo is derived from ZaneyOS and Black Don's config.
- `modules/home/webapp.nix`, `modules/core/login.nix`, `modules/core/print-test.nix`, `dotfiles/.config/git/config`, and the matugen Obsidian path contain the author's personal values (apps, username, printer, email).
