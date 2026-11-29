{ lib, pkgs, config, ... }:
with lib;
let
  cfg = config.drivers.amdgpu;
in
{
  options.drivers.amdgpu = {
    enable = mkEnableOption "Enable AMD Drivers";
  };

  config = mkIf cfg.enable {
    systemd.tmpfiles.rules = [ "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.rocmPackages.clr}" ];
    services.xserver.videoDrivers = [ "amdgpu" ];
    
    # enable amd gpu monitoring in btop (pkgs.btop is installed in modules/core/packages.nix)
    nixpkgs.overlays = [
      (final: prev: { btop = prev.btop.override { rocmSupport = true; }; })
    ];
  };
}
