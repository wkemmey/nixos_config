{
  pkgs,
  inputs,
  username,
  config,
  ...
}:
let
  unstable = inputs.unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  programs = {
    dconf.enable = true;
    seahorse.enable = true;
    fuse.userAllowOther = true;
    mtr.enable = true;
    # gnome-keyring-daemon is enabled in services.nix, so i don't think we ned gnupg.agent
    #gnupg.agent = {
    #  enable = true;
    #  enableSSHSupport = true;
    #};
    # git itself; user settings live in the ~/.config/git/config dotfile
    git.enable = true;
    # starship prompt; user settings live in the ~/.config/starship.toml dotfile
    starship.enable = true;
    # pywalfox's native host manifest is the ~/.mozilla/native-messaging-hosts/pywalfox.json dotfile
    firefox.enable = true;
    # localsend via its module (instead of a plain package) so openFirewall opens port 53317,
    # which is needed for other devices to discover this machine and send files to it
    localsend = {
      enable = true;
      openFirewall = true;
    };
    _1password-gui = {
      enable = true;
      # lets 1password integrate with polkit (system authentication)
      polkitPolicyOwners = [ username ];
    };
  };

  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    # terminal emulators and launchers
    fuzzel # dmenu picker (emoji picker)

    # disk usage utilities
    duf # modern disk usage viewer (for user)
    gdu # graphical disk usage analyzer (for user)

    # hardware information and control
    brightnessctl # screen brightness control (for user)
    inxi # comprehensive system information tool (used by fastfetch)
    lm_sensors # hardware temperature monitoring (for user)
    lshw # detailed hardware information (for user)
    mesa-demos # gpu info tools (used by inxi/fastfetch for gpu info)
    pciutils # pci device inspection tools (for user)
    usbutils # usb device tools (for user)

    # file management and archiving
    file-roller # archive manager gui (for user)
    unrar # rar archive support (for user)
    unzip # zip archive support (for user)
    p7zip # 7z/rar archive support (yazi archive preview)

    # text editors
    gnome-text-editor # simple graphical text editor (for user; gtk4, uses the gtk dotfiles)

    # image and graphics
    eog # image viewer (for user)
    gimp # advanced photo editor (for user)
    imagemagick # image toolkit (yazi preview for avif/heic/jxl/svg)

    # audio and video
    ffmpeg # video/audio encoding and editing (for user; yazi video preview)
    mpv # versatile video player (for user)
    pavucontrol # audio level and device control (for user)
    playerctl # media player control through scripts (for user)

    # media applications
    picard # music metadata editor and cover art downloader (for user)
    kdePackages.kdenlive # video editor (for user)

    # productivity and utilities
    dropbox-cli # cloud storage and file sync (for user)
    obsidian # note-taking app
    quickemu # fast vm creation tool
    quickgui # optional gui for quickemu

    # communication apps
    slack # team chat

    # web browsers (firefox is enabled via programs.firefox above)
    pywalfox-native # pywalfox cli (matugen post_hook runs `pywalfox update`; also the manifest dotfile's path)
    google-chrome # chrome for the --app= web apps in modules/home/webapp.nix; also usable interactively

    # networking utilities
    gping # graphical ping tool (for user)
    wget # file download tool (for user)

    # terminal utilities and tools
    jq # json processor (used by matugen vscode color merge script; yazi json preview)
    killall # kill all instances of a program (for user)
    onefetch # git repository information display (for user)
    ripgrep # fast grep alternative (for user; yazi 'S' search)
    socat # socket utility (used by screenshootin script)

    # system utilities
    libnotify # desktop notification support (used by emopicker + dictate scripts)
    xwayland-satellite # xwayland support outside compositor (used by niri.nix for x11 app support)
    smartmontools # smartctl for manual disk health checks (smartd daemon is in services.nix)

    # development tools
    gum # shell script styling and prompts (for user)
    popsicle # usb flasher utility (for user)
    helix # modal text editor (for user)
    unstable.opencode # terminal ai coding agent (unstable)
    herdr # terminal multiplexer for running coding agents (for user)

    # development environment tools
    unstable.devenv # declarative development environments (for user)

    # nix language tools
    nixfmt # nix code formatter (for user)
    nixd # nix language server (for user)

    # document tools
    poppler-utils # pdf rendering tools (yazi pdf preview)

    # packages for dotfiles-managed configs
    fastfetch # system info
    fd # find alternative (for yazi 's' search)
    foot # terminal emulator
    fzf # fuzzy finder (shell + yazi 'z' jump)
    gh # github cli
    lazygit # git tui
    bat # cat with syntax highlighting
    bat-extras.batman # man pages with bat
    bat-extras.batpipe # bat preprocessor for various file types
    # system monitor; the gpu-enabled build matches the driver enabled by the profile
    (
      if config.drivers.nvidia.enable then
        btop-cuda
      else if config.drivers.amdgpu.enable then
        btop-rocm
      else
        btop
    )
    cava # audio visualizer
    eza # modern ls replacement
    tealdeer # tldr client
    zoxide # smart directory jumper (shell cd + yazi 'Z' jump)
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default # noctalia shell

    # wayland utilities
    wl-clipboard # wayland clipboard utilities (wl-copy, wl-paste) - used by clipboard history, color picker, scripts
    udiskie # usb drive automounter
    matugen # material you color generator for theming

    # cursor and icon themes
    bibata-cursors
    tela-icon-theme
    adw-gtk3

    # fish plugins
    fishPlugins.fzf-fish
    fishPlugins.autopair
    fishPlugins.done
    fishPlugins.sponge
  ];

}
