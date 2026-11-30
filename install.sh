#!/usr/bin/env bash

######################################
# Whit's NixOS Config - Installer
######################################
#
# Interactive helper that creates a new host (hosts/<hostname>/) and registers
# it in flake.nix, matching the layout described in README.md and AGENTS.md.
#
# Run this from the repo root on an already-installed NixOS system (it does
# not partition or format disks). The repo is normally cloned to
# ~/nixos_config; the directory name is used for nixosConfigDir below.

set -euo pipefail

# ---- colors ---------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# ---- print helpers --------------------------------------------------------
print_header() {
  echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${NC}"
  echo -e "${GREEN}║ ${1}${NC}"
  echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${NC}"
}

print_error()   { echo -e "${RED}✗ Error: ${1}${NC}"; }
print_success() { echo -e "${GREEN}✓ ${1}${NC}"; }
print_info()    { echo -e "${BLUE}ℹ ${1}${NC}"; }
print_warn()    { echo -e "${YELLOW}⚠ ${1}${NC}"; }

# prompt for a yes/no answer; returns 0 for yes, 1 for no
ask_yes_no() {
  local prompt="$1" default="$2" hint answer
  if [ "$default" = "y" ]; then hint="[Y/n]"; else hint="[y/N]"; fi
  while true; do
    read -r -p "$prompt $hint: " answer
    case "${answer,,}" in
      y|yes) return 0 ;;
      n|no)  return 1 ;;
      "")    [ "$default" = "y" ] && return 0 || return 1 ;;
      *)     echo "  Please answer y or n." ;;
    esac
  done
}

# ---- welcome --------------------------------------------------------------
clear
print_header "Whit's NixOS Config - Installation"
echo ""
print_info "This creates a new machine (host) and registers it in flake.nix."
print_info "It does NOT partition disks; run it on an already-installed NixOS."
echo ""

# ---- verify environment ---------------------------------------------------
print_header "System verification"
if ! grep -qi nixos /etc/os-release; then
  print_error "This installer requires NixOS."
  exit 1
fi
print_success "Running on NixOS"

for dep in git lspci sudo nixos-version; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    print_error "Missing dependency: $dep"
    echo "  Install with: nix-shell -p git pciutils"
    exit 1
  fi
done
print_success "Dependencies found"

# must run from the repo root, not a subdirectory or a copy
if [ ! -f flake.nix ] || [ ! -d hosts ] || [ ! -d modules ]; then
  print_error "Run this from the repo root (the directory containing flake.nix)."
  exit 1
fi
echo ""

# ---- repo directory name --------------------------------------------------
# this becomes nixosConfigDir; dotbot links dotfiles from ~/<name>/dotfiles,
# and the nxcd shortcut assumes ~/nixos_config, so the default is the current
# directory's name (normally "nixos_config").
print_header "Repository directory"
repo_dir=$(basename "$PWD")
read -r -p "Repo directory name under ~ (nixosConfigDir) [$repo_dir]: " nixos_config_dir
nixos_config_dir=${nixos_config_dir:-$repo_dir}
print_success "nixosConfigDir: $nixos_config_dir"
echo ""

# ---- hostname -------------------------------------------------------------
print_header "Hostname"
while true; do
  read -r -p "Hostname [nixos-desktop]: " hostname
  hostname=${hostname:-nixos-desktop}
  if [[ "$hostname" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$ ]]; then
    break
  fi
  print_error "Invalid hostname. Use only letters, numbers, and hyphens."
done

if [ -d "hosts/$hostname" ]; then
  print_error "hosts/$hostname already exists. Remove it first or choose another name."
  exit 1
fi
print_success "Hostname: $hostname"
echo ""

# ---- user -----------------------------------------------------------------
print_header "User"
current_user=${USER:-$(whoami)}
read -r -p "Username [$current_user]: " username
username=${username:-$current_user}
read -r -p "Full name (shown on the account) [$username]: " user_full_name
user_full_name=${user_full_name:-$username}
print_success "User: $username ($user_full_name)"

print_warn "modules/core/login.nix hardcodes passwordless-sync-users = [ \"whit\" ]"
print_warn "and the greeter keyboard layout \"us\". If you chose a different"
print_warn "username or layout, edit that file after installing."
echo ""

# ---- timezone and keyboard ------------------------------------------------
print_header "Timezone and keyboard"
read -r -p "Timezone [America/New_York]: " timezone
timezone=${timezone:-America/New_York}
read -r -p "Console keymap [us]: " console_key_map
console_key_map=${console_key_map:-us}
print_success "Timezone: $timezone, keymap: $console_key_map"
echo ""

# ---- gpu profile ----------------------------------------------------------
print_header "GPU profile"
profile=""
gpu_lines=$(lspci -nn 2>/dev/null | grep -Ei '\[03[0-9a-f]{2}\]' || true)

has_vm=false; has_nvidia=false; has_intel=false; has_amd=false
if [ -n "$gpu_lines" ]; then
  echo "$gpu_lines" | grep -Eiq 'virtio|vmware|qemu|virtualbox' && has_vm=true
  echo "$gpu_lines" | grep -Eiq 'nvidia' && has_nvidia=true
  echo "$gpu_lines" | grep -Eiq 'intel' && has_intel=true
  echo "$gpu_lines" | grep -Eiq 'amd|ati|radeon' && has_amd=true
fi

if $has_vm; then
  profile="vm"
elif $has_nvidia && $has_intel; then
  profile="nvidia-laptop"
elif $has_nvidia; then
  profile="nvidia"
elif $has_amd; then
  profile="amd"
elif $has_intel; then
  profile="intel"
fi

if [ -n "$profile" ]; then
  print_success "Detected GPU profile: $profile"
  if ! ask_yes_no "Is this correct?" "y"; then
    profile=""
  fi
fi

if [ -z "$profile" ]; then
  echo "Available profiles: amd, intel, nvidia, nvidia-laptop, vm"
  while true; do
    read -r -p "GPU profile [amd]: " profile
    profile=${profile:-amd}
    case "$profile" in
      amd|intel|nvidia|nvidia-laptop|vm) break ;;
      *) print_error "Choose one of: amd, intel, nvidia, nvidia-laptop, vm" ;;
    esac
  done
fi

intel_id="PCI:0:2:0"
nvidia_id="PCI:1:0:0"
if [ "$profile" = "nvidia-laptop" ]; then
  print_info "PRIME offload needs both GPU bus IDs. Here are your graphics devices:"
  echo ""
  lspci | grep -Ei 'vga|3d|display' || true
  echo ""
  print_info "Use the address in the first column, in PCI form:"
  print_info "  e.g. 00:02.0 -> PCI:0:2:0  (drop leading zeros, prefix PCI:)"
  echo ""
  read -r -p "Intel GPU bus ID [PCI:0:2:0]: " intel_id
  intel_id=${intel_id:-PCI:0:2:0}
  read -r -p "Nvidia GPU bus ID [PCI:1:0:0]: " nvidia_id
  nvidia_id=${nvidia_id:-PCI:1:0:0}
fi

if [ "$profile" = "nvidia" ]; then
  print_warn "drivers.nvidia.open defaults to true (Turing / RTX 20xx and newer)."
  print_warn "For Pascal (GTX 10xx) or older, set drivers.nvidia.open = false in your host."
fi

print_success "GPU profile: $profile"
echo ""

# ---- state version --------------------------------------------------------
print_header "stateVersion"
detected_release=$(nixos-version | cut -d. -f1,2)
read -r -p "stateVersion (release first installed with) [$detected_release]: " state_version
state_version=${state_version:-$detected_release}
print_warn "stateVersion must never change after install; it is not the running version."
print_success "stateVersion: $state_version"
echo ""

# ---- optional features ----------------------------------------------------
print_header "Optional features"
print_info "Answer y to enable now; flip these later in hosts/$hostname/variables.nix."

enable_vpn="false"; enable_print="false"; enable_print_maintenance="false"
enable_gaming="false"; enable_syncthing="false"; enable_nfs="false"
enable_virtualisation="false"

if ask_yes_no "NordVPN over WireGuard (enableVPN)?" "n"; then enable_vpn="true"; fi
if ask_yes_no "Printing and scanning, CUPS (enablePrint)?" "n"; then
  enable_print="true"
  if ask_yes_no "Weekly print-head test page (enablePrintMaintenance)?" "n"; then
    enable_print_maintenance="true"
  fi
fi
if ask_yes_no "Gaming: Steam, Heroic, Lutris, gamescope (enableGamingSupport)?" "n"; then
  enable_gaming="true"
fi
if ask_yes_no "Syncthing file sync (enableSyncthing)?" "n"; then enable_syncthing="true"; fi
if ask_yes_no "NFS server (enableNFS)?" "n"; then enable_nfs="true"; fi
if ask_yes_no "Virtualisation: Docker, libvirt, virt-manager (enableVirtualisation)?" "n"; then
  enable_virtualisation="true"
fi
echo ""

# ---- optional paths -------------------------------------------------------
print_header "Optional paths"
vpn_config_dir=""
if [ "$enable_vpn" = "true" ]; then
  print_info "The VPN key lives outside the repo; see the VPN section of README.md."
  read -r -p "Directory holding nordlynx.key [$vpn_config_dir]: " vpn_config_dir
fi

read -r -p "Monitor resolution for wallpapers [3840x2160]: " monitor_resolution
monitor_resolution=${monitor_resolution:-3840x2160}

print_info "wallpaperDirectory: a folder of wallpapers, with subfolders named by"
print_info "resolution. Leave empty to use the repo's default wallpapers."
read -r -p "Wallpaper root directory []: " wallpaper_dir

print_info "obsidianVaultDir: an Obsidian vault to git-back up every 30 minutes."
print_info "Leave empty to disable the timer (only enable on one machine per vault)."
read -r -p "Obsidian vault path []: " obsidian_vault_dir
echo ""

# ---- summary --------------------------------------------------------------
print_header "Configuration summary"
echo -e "  Hostname:      ${GREEN}$hostname${NC}"
echo -e "  Username:      ${GREEN}$username${NC} ($user_full_name)"
echo -e "  Repo dir:      ${GREEN}$nixos_config_dir${NC}"
echo -e "  Timezone:      ${GREEN}$timezone${NC}"
echo -e "  Keymap:        ${GREEN}$console_key_map${NC}"
echo -e "  GPU profile:   ${GREEN}$profile${NC}"
[ "$profile" = "nvidia-laptop" ] && echo -e "  Bus IDs:       ${GREEN}$intel_id / $nvidia_id${NC}"
echo -e "  stateVersion:  ${GREEN}$state_version${NC}"
echo ""
echo -e "  enableVPN:             ${BLUE}$enable_vpn${NC}"
echo -e "  enablePrint:           ${BLUE}$enable_print${NC}"
echo -e "  enablePrintMaintenance:${BLUE}$enable_print_maintenance${NC}"
echo -e "  enableGamingSupport:   ${BLUE}$enable_gaming${NC}"
echo -e "  enableSyncthing:       ${BLUE}$enable_syncthing${NC}"
echo -e "  enableNFS:             ${BLUE}$enable_nfs${NC}"
echo -e "  enableVirtualisation:  ${BLUE}$enable_virtualisation${NC}"
echo ""

if ! ask_yes_no "Create this host?" "y"; then
  echo "Cancelled."
  exit 0
fi

# ---- generate host files --------------------------------------------------
print_header "Generating host configuration"
mkdir -p "hosts/$hostname"

# hardware config (filesystems, swap, kernel modules) from the running system
print_info "Running nixos-generate-config (needs sudo)..."
sudo nixos-generate-config --show-hardware-config > "hosts/$hostname/hardware.nix"
print_success "Generated hardware.nix"

cat > "hosts/$hostname/variables.nix" << EOF
{
  # the name of this repo; should be in /home/${username}/
  nixosConfigDir = "${nixos_config_dir}";

  # user info
  userFullName = "${user_full_name}";

  # monitor resolution is used for wallpaper selection
  monitorResolution = "${monitor_resolution}";

  # preferred wallpaper root; if this directory is missing or "", default wallpapers are used
  wallpaperDirectory = "${wallpaper_dir}";

  # nordvpn configuration files (contain sensitive info; do not commit to git)
  vpnConfigDirectory = "${vpn_config_dir}";

  # for nvidia prime support (update if using nvidia-laptop profile; unused otherwise)
  # run 'lspci | grep VGA' to find your actual gpu ids
  intelID = "${intel_id}";
  nvidiaID = "${nvidia_id}";

  # system configuration
  timeZone = "${timezone}";
  consoleKeyMap = "${console_key_map}";

  # default applications
  defaultShell = "fish"; # currently unused; the shell is hardcoded to fish in user.nix

  # obsidian vault git backup (systemd timer in modules/core/obsidian.nix)
  # set to the absolute path of the vault to back up to GitHub; leave empty to
  # disable the timer. run on only ONE machine that holds the vault.
  obsidianVaultDir = "${obsidian_vault_dir}";

  # optional features
  enableVPN = ${enable_vpn};               # nordvpn via wireguard; requires nordvpn subscription
  enableNFS = ${enable_nfs};
  enablePrint = ${enable_print};
  enableGamingSupport = ${enable_gaming};  # gaming controllers, gamescope, protonup-qt
  enableSyncthing = ${enable_syncthing};   # syncthing file synchronization
  enableVirtualisation = ${enable_virtualisation}; # docker, libvirtd, virt-manager
  enablePrintMaintenance = ${enable_print_maintenance}; # weekly print test page (keep heads from drying)

  # release this machine was first installed with; NEVER change it after install
  # (it is not the nixos version in use). used for system.stateVersion and
  # home.stateVersion.
  stateVersion = "${state_version}";
}
EOF
print_success "Generated variables.nix"

cat > "hosts/$hostname/default.nix" << 'EOF'
{ ... }:
{
  imports = [
    ./hardware.nix
    ./host-packages.nix
  ];

  # add host-specific kernel parameters or boot settings here, for example:
  # boot.kernelParams = [ "loglevel=4" ];
}
EOF
print_success "Generated default.nix"

cat > "hosts/$hostname/host-packages.nix" << 'EOF'
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # add host-specific packages here
  ];
}
EOF
print_success "Generated host-packages.nix"

# ---- register in flake.nix ------------------------------------------------
print_header "Registering host in flake.nix"
if grep -qE "^[[:space:]]*${hostname} = mkHost" flake.nix; then
  print_info "$hostname already exists in flake.nix; skipping."
else
  if ! awk -v host="$hostname" -v prof="$profile" -v user="$username" '
    /nixosConfigurations = {$/ {
      print
      print "        " host " = mkHost {"
      print "          hostname = \"" host "\";"
      print "          profile = \"" prof "\";"
      print "          username = \"" user "\";"
      print "        };"
      print ""
      next
    }
    { print }
  ' flake.nix > flake.nix.tmp; then
    rm -f flake.nix.tmp
    print_error "Failed to update flake.nix"
    exit 1
  fi
  mv flake.nix.tmp flake.nix
  print_success "Added $hostname to flake.nix"
fi
echo ""

# ---- make the new files visible to the flake ------------------------------
if [ -d .git ]; then
  git add hosts/"$hostname" flake.nix 2>/dev/null || true
  print_success "Staged new host files (not committed)"
else
  print_warn "No .git directory found; the flake may not see untracked files."
  print_warn "Run 'git init && git add .' before building if evaluation fails."
fi
echo ""

# ---- validate -------------------------------------------------------------
print_header "Validating configuration"
export NIX_CONFIG="experimental-features = nix-command flakes"
print_info "Evaluating the new host (downloads flake inputs on first run)..."
if ! nix eval --raw ".#nixosConfigurations.$hostname.config.system.build.toplevel.drvPath" >/dev/null 2>&1; then
  print_error "Evaluation failed."
  print_info "Check hosts/$hostname/ and flake.nix, then re-run:"
  echo "  nix eval .#nixosConfigurations.$hostname.config.system.build.toplevel.drvPath"
  exit 1
fi
print_success "Configuration evaluates"
echo ""

# ---- build and switch -----------------------------------------------------
print_header "Building system configuration"
echo -e "${YELLOW}This downloads and builds packages and can take 10-20 minutes.${NC}"
echo ""

if ! ask_yes_no "Build and switch now?" "y"; then
  echo ""
  print_info "Build manually later with:"
  echo -e "  ${GREEN}cd ~/$nixos_config_dir && sudo nixos-rebuild switch --flake .#$hostname${NC}"
  exit 0
fi

if sudo env NIX_CONFIG="experimental-features = nix-command flakes" \
  nixos-rebuild switch --flake .#"$hostname"; then
  echo ""
  print_header "Installation successful"
  print_success "System installed and switched to $hostname"
  echo ""
  print_info "What's next:"
  echo -e "  1. Config lives in: ${GREEN}hosts/$hostname/${NC}"
  echo -e "  2. Edit personal values: ${GREEN}modules/core/login.nix${NC} (username, keyboard),"
  echo -e "     ${GREEN}dotfiles/.config/git/config${NC} (name, email), and the monitor"
  echo -e "     outputs in ${GREEN}dotfiles/.config/niri/config.kdl${NC}."
  echo -e "  3. Rebuild after changes with: ${GREEN}nxr${NC} (or sudo nixos-rebuild switch --flake .#$hostname)"
  echo ""

  if ask_yes_no "Restart now?" "y"; then
    print_info "Restarting in 5 seconds... (Ctrl+C to cancel)"
    sleep 5
    sudo reboot
  else
    print_info "Restart when ready to complete setup:"
    echo -e "  ${GREEN}sudo reboot${NC}"
  fi
else
  echo ""
  print_error "Build failed"
  echo ""
  print_info "To retry manually:"
  echo -e "  ${GREEN}cd ~/$nixos_config_dir${NC}"
  echo -e "  ${GREEN}sudo nixos-rebuild switch --flake .#$hostname${NC}"
  exit 1
fi
