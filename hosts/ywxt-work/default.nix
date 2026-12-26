{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
  ];

  networking.hostName = "ywxt-work";
  services.blue-agent = {
    secretsFile = ../../secrets/ywxt-work-blue-agent.yaml;
  };
  services.univpn = {
    secretsFile = ../../secrets/ywxt-work-univpn.yaml;
  };
  services.tailscale-client = {
    secretsFile = ../../secrets/ywxt-work-tailscale.yaml;
  };

  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";

  desktop.monitors = [
    {
      name = "DP-1";
    }
  ];

  system.stateVersion = "26.05";
}
