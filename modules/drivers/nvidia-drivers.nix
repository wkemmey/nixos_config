{ lib, config, ... }:
let
  cfg = config.drivers.nvidia;
in
{
  options.drivers.nvidia = {
    enable = lib.mkEnableOption "Nvidia drivers";
    open = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Use the nvidia open-source kernel module (not the third-party "nouveau"
        driver). Supported on Turing (RTX 20xx / GTX 16xx) and newer, including
        the RTX 30xx and 40xx series, and recommended by nvidia for those gpus.
        Set to false for Pascal (GTX 10xx) and older, which the open module
        does not support. Full list: https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      # modesetting is required for wayland compositors (niri); it also turns on
      # nvidia-drm.fbdev automatically
      modesetting.enable = true;
      # saves and restores vram across suspend/resume; off by default, set to true
      # if you suspend and see a corrupted display or a failed resume
      powerManagement.enable = false;
      # fine-grained power management (turns the gpu off when idle); only valid
      # together with prime offload on a laptop (turing or newer), so leave false
      powerManagement.finegrained = false;
      # kernel module flavor; see the drivers.nvidia.open option above
      open = cfg.open;
      # enable the nvidia settings menu, accessible via `nvidia-settings`
      nvidiaSettings = true;
      # stable = the driver branch nixpkgs considers safest; "latest" tracks
      # the newest release and can break after a flake update
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
  };
}
