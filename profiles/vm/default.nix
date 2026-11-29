{ host, ... }: {
  imports = [
    ../../hosts/${host}
    ../../modules/drivers
    ../../modules/core
  ];
  # enable guest services (all gpu drivers default to off)
  vm.guest-services.enable = true;
}
