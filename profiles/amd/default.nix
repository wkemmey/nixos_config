{ host, ... }: {
  imports = [
    ../../hosts/${host}
    ../../modules/drivers
    ../../modules/core
  ];
  # enable gpu drivers (all others default to off)
  drivers.amdgpu.enable = true;
}
