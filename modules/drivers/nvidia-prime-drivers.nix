{ lib, config, ... }:
let
  cfg = config.drivers.nvidia-prime;
in
{
  options.drivers.nvidia-prime = {
    enable = lib.mkEnableOption "Nvidia Prime hybrid gpu offload";
    # no defaults: bus ids differ per machine, so set them in the host's
    # variables.nix (run 'lspci | grep VGA' to find them)
    intelBusID = lib.mkOption {
      type = lib.types.str;
      example = "PCI:0:2:0";
      description = "PCI bus id of the intel gpu.";
    };
    nvidiaBusID = lib.mkOption {
      type = lib.types.str;
      example = "PCI:1:0:0";
      description = "PCI bus id of the nvidia gpu.";
    };
  };

  config = lib.mkIf cfg.enable {
    hardware.nvidia.prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      intelBusId = cfg.intelBusID;
      nvidiaBusId = cfg.nvidiaBusID;
    };
  };
}
