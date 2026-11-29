# TODO

- once the next version of niri releases, consider setting up press and release options for mod+v
  to enable push-to-talk

- setup AGENTS.md

- removed pkg-config; may need to be added to devenv's

Looking at your system, here are some good candidates for matugen integration:

Already Integrated ✅
Noctalia (shell/bar)
Niri (compositor borders/focus)
Foot (terminal)
Fuzzel (launcher - via emoji picker)
VS Code
Fastfetch (system info)
Firefox (via Pywalfox)
gtk (thunar, gedit)

Worth Integrating

Helix - Your helix editor could match
Yazi - File manager colors
Btop/Bottom/Htop - System monitors
Bat - Code viewer
Starship - Prompt colors (though it already has some theming)

Lower Priority:

Lazygit - Git TUI colors





software that i currently use in windows:

calibre
calculator
anki
davinci or similar

don't forget to save my wallpaper dump from pictures






sonos





is it possible to remove all the generated color files from my repo, so i don't get a bunch of changed files just by changing wallpaper?  be careful not to break the initial install--might need to run matugen hooks upon install to generate the missing color files.
make some sensible niri bindings based around the jkli keys, and make helix use those too




should i make poweronboot false for laptops?

Enable Hardware Acceleration in NixOS

    If you have an NVIDIA GPU:
    Enable NVIDIA's VA-API translation layer (nvidia-vaapi-driver) so browsers and media players can hardware-decode AV1/HEVC/VP9 streams:
    Nix

    { pkgs, ... }:
    {
      hardware.graphics = {
        enable = true;
        extraPackages = with pkgs; [
          nvidia-vaapi-driver
        ];
      };
      environment.sessionVariables = {
        NVD_BACKEND = "direct";
        MOZ_DISABLE_RDD_SANDBOX = "1"; # Needed for Firefox hardware decode on NVIDIA
      };
    }

    If you have an Intel or AMD GPU:
    Enable VA-API drivers (intel-media-driver for newer Intel or mesa for AMD):
    Nix

    { pkgs, ... }:
    {
      hardware.graphics = {
        enable = true;
        extraPackages = with pkgs; [
          intel-media-driver # For Intel Broadwell (Gen 8) and newer
          libvdpau-va-gl
        ];
      };
    }





In the 26.11 ntfs.nix, boot.supportedFilesystems = [ "ntfs" ] installs the new ntfsprogs-plus tools instead of ntfs3g when the kernel is 7.1 or newer. It installs ntfs3g only for older kernels or when ntfs-3g is enabled explicitly. Your mounts use fsType = "ntfs-3g" on the zen kernel. Whether this bites depends on the kernel version, which I haven't checked. If you upgrade to a 7.1+ kernel and the mounts fail, set boot.supportedFilesystems = [ "ntfs-3g" ];. I haven't checked how 26.05 handles that name, so test it in a nixos-rebuild build first.




Remove the gnupg.agent block from packages.nix:11-14. Without it, SSH_AUTH_SOCK stops pointing at gpg-agent.
After the rebuild, check echo $SSH_AUTH_SOCK. It should be ssh. The gcr socket unit sets that variable in the systemd user environment, but I haven't confirmed that a terminal launched from niri inherits it.
If it's empty, set it in your session with environment.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/gcr/ssh";, or export it in config.fish.
