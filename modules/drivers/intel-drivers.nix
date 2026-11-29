{ lib, pkgs, config, ... }:
let
  cfg = config.drivers.intel;
in
{
  options.drivers.intel = {
    enable = lib.mkEnableOption "Intel graphics drivers";
  };

  config = lib.mkIf cfg.enable {
    # hardware.graphics itself is enabled in modules/core/hardware.nix
    hardware.graphics.extraPackages = with pkgs; [
      intel-media-driver # va-api (iHD) video acceleration, broadwell and newer
      vpl-gpu-rt # quick sync (oneVPL) video encode/decode, 11th gen and newer
    ];
  };
}
