{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.flclash;
  primaryUser = config.local.primaryUser;
  flclashHelper = pkgs.writeShellScript "flclash-helper" ''
    export FLCLASH_HELPER_OWNER_UID="$(${pkgs.coreutils}/bin/id -u ${primaryUser})"
    export FLCLASH_HELPER_OWNER_GID="$(${pkgs.coreutils}/bin/id -g ${primaryUser})"
    exec ${pkgs.flclash}/bin/flclash-helper
  '';
in

{
  options.services.flclash.enable = lib.mkEnableOption "FlClash proxy client and privileged TUN helper";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.flclash ];

    # FlClash's Linux TUN design uses its bundled privileged helper. The
    # helper starts FlClashCore through /run/flclash/helper.sock for the
    # configured desktop user.
    #
    # The app rejects a helper whose executable is not in the same
    # directory as the running app (helper_client.dart compares the /ping
    # reply's current_exe() against its own dir). A nixos-rebuild switch
    # restarts this unit with the new store path, so a FlClash instance
    # still running from the previous generation loses TUN authorization
    # ("helper executable path mismatch") until the app itself is
    # restarted. Restart the FlClash app after switching generations.
    systemd.services.flclash-helper = {
      description = "FlClash Helper Service";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-pre.target" ];
      serviceConfig = {
        ExecStart = flclashHelper;
        # The helper binds /run/flclash/helper.sock at 0660 and never chowns
        # it, so its group becomes the socket's group.
        Group = config.users.users.${primaryUser}.group;
        Restart = "on-failure";
        RestartSec = "5s";
        RuntimeDirectory = "flclash";
        RuntimeDirectoryMode = "0755";
      };
    };
  };
}
