{ pkgs, inputs, username, host, profile, ... }:
let
  variables = import ../../hosts/${host}/variables.nix;
  inherit (variables) userFullName stateVersion;
in
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  # enable fish system-wide for vendor completions
  programs.fish.enable = true;

  home-manager = {
    useUserPackages = true;
    useGlobalPkgs = false;
    backupFileExtension = "backup";
    extraSpecialArgs = {
      inherit
        inputs
        username
        host
        profile
        ;
    };
    users.${username} = {
      imports = [ ./../home ];
      home = {
        username = "${username}";
        homeDirectory = "/home/${username}";
        inherit stateVersion;
      };
    };
  };
  users.mutableUsers = true;
  users.users.${username} = {
    isNormalUser = true;
    description = "${userFullName}";
    extraGroups = [
      "docker"
      "libvirtd" # for virtmanager
      "lp"
      "networkmanager"
      "scanner"
      "wheel" # sudo access
    ];
    # use fish as default shell
    shell = pkgs.fish;
    ignoreShellProgramCheck = true;
  };
  nix.settings.allowed-users = [ "${username}" ];
  # allow user to manage binary caches for devenv
  nix.settings.trusted-users = [ "root" "${username}" ];
}
