{ pkgs, ... }:
{
  imports = [
    ./hardware.nix
    ./host-packages.nix
  ];

  # disable amd_pstate driver; ryzen 9 3900 (zen 2) uses acpi-cpufreq
  # use modern kernel flag syntax so the driver does not attempt per-core init
  # set loglevel=4 to suppress debug messages and non-critical warnings during boot
  boot.kernelParams = [
    "amd_pstate=disable"
    "loglevel=4"
  ];

  # ntfs data drives, mounted with the in-kernel ntfs3 driver (faster than the
  # fuse ntfs-3g); uid/gid map ownership to the user and dmask/fmask give files
  # 0644 and directories 0755
  boot.supportedFilesystems = [ "ntfs" ];

  fileSystems."/mnt/apps1" = {
    device = "/dev/disk/by-uuid/A45AE3745AE34222";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
    ];
  };

  fileSystems."/mnt/apps2" = {
    device = "/dev/disk/by-uuid/7E76FA8876FA4107";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
    ];
  };

  fileSystems."/mnt/storage" = {
    device = "/dev/disk/by-uuid/B8EA71A3EA715E96";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
    ];
  };

  fileSystems."/mnt/data" = {
    device = "/dev/disk/by-uuid/D62A542A2A5409BF";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
    ];
  };
}
