{ ... }:

{
  imports = [ ../apps/flclash.nix ];

  networking = {
    networkmanager.enable = true;
    firewall.enable = true;
    firewall.checkReversePath = "loose";
    firewall.trustedInterfaces = [ "Mihomo" ];
  };

  services.flclash.enable = true;
  services.flclash.autostart = true;
  services.timesyncd.enable = true;
}
