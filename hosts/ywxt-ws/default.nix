{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
  ];

  networking.hostName = "ywxt-ws";
  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";

  desktop.monitors = [
    {
      name = "DP-1";
      mode = "3840x2160";
      scale = 1.6667;
      transform = "normal";
      position = {
        x = 0;
        y = 0;
      };
    }
  ];

  system.stateVersion = "26.05";
}
