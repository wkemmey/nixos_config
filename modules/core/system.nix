{ host, pkgs, ... }:
let
  inherit (import ../../hosts/${host}/variables.nix) consoleKeyMap timeZone stateVersion;
in
{
  nix = {
    settings = {
      download-buffer-size = 250000000;
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      substituters = [
        "https://cache.nixos.org" # default nixos binary cache
        "https://devenv.cachix.org" # pre-built devenv packages (avoids building from source)
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      ];
    };
  };

  # expose libraries to unpatched binaries that expect a standard /usr/lib
  # layout; the vs code copilot extension needs openssl (libssl.so.3 and
  # libcrypto.so.3) for its native tls certificate parsing, which nix does not
  # put on the library search path by default
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      openssl
    ];
  };

  time.timeZone = "${timeZone}";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # force electron apps (vscode, etc.) to use native wayland rendering
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    # tells electron apps to use wayland natively if available
    # note: auto is typically safer than wayland directly
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
  };

  console.keyMap = "${consoleKeyMap}";
  system.stateVersion = stateVersion; # set per host in variables.nix; do not change!
}
