{
  config,
  lib,
  pkgs,
  ...
}:

let
  user = config.local.primaryUser;
in

{
  options.local.primaryUser = lib.mkOption {
    type = lib.types.strMatching "[a-z_][a-z0-9_-]*";
    description = "Local account trusted by Nix and selected for private user services and SSH configuration.";
  };

  config = {
    assertions = [
      {
        assertion = config.users.users.${user}.isNormalUser or false;
        message = "local.primaryUser must name a declared normal user, got '${user}'.";
      }
    ];

    users.users.ywxt = {
      isNormalUser = true;
      description = "ywxt";
      shell = pkgs.fish;
      extraGroups = [
        "wheel"
        "networkmanager"
        "docker"
        "video"
        "audio"
      ];
    };

    programs.fish.enable = true;
    security.sudo.wheelNeedsPassword = true;
  };
}
