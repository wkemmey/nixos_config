{ pkgs, ... }:
{
  boot = {
    kernelPackages = pkgs.linuxPackages_zen;

    kernel.sysctl = {
      "vm.max_map_count" = 2147483642;
    };

    loader.systemd-boot = {
      enable = true;
      configurationLimit = 20;
    };

    loader.efi.canTouchEfiVariables = true;
    plymouth.enable = true;
  };
}
