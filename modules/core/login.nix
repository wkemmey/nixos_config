{ inputs, ... }:
{
  imports = [ inputs.noctalia-greeter.nixosModules.default ];

  services.displayManager.noctalia-greeter = {
    enable = true;
    passwordless-sync-users = [ "whit" ];
    settings = {
      keyboard.layout = "us";
      cursor.size = 24;
      appearance.font_family = "Ubuntu";
      clock.time_font_size = 64;
      clock.date_font_size = 18;
    };
  };
}