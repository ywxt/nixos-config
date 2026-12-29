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
  options.services.flclash = {
    enable = lib.mkEnableOption "FlClash proxy client and privileged TUN helper";
    autostart = lib.mkEnableOption "starting FlClash with the graphical session";
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      environment.systemPackages = [ pkgs.flclash ];

      # FlClash rewrites ~/.local/share/applications/flclash-url-handler.desktop
      # on every launch with its raw, generation-bound store path as Exec.
      # Pin the clash:// scheme defaults to the packaged desktop file
      # (Exec=flclash, resolved through the generation-stable wrapper) so
      # links never depend on scan order or the app-written file. The
      # app-written NoDisplay entry stays behind as an inert association.
      xdg.mime.defaultApplications = {
        "x-scheme-handler/clash" = "flclash.desktop";
        "x-scheme-handler/clashmeta" = "flclash.desktop";
        "x-scheme-handler/flclash" = "flclash.desktop";
      };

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
    }

    (lib.mkIf cfg.autostart {
      # A system XDG autostart entry, picked up by
      # systemd-xdg-autostart-generator (graphical-session.target) and by
      # any DE honoring /etc/xdg/autostart. Exec must go through the stable
      # /run/current-system path: the wrapper sets LD_LIBRARY_PATH so the
      # bare-name dlopen of libnative.so succeeds, and the symlink follows
      # the active generation instead of pinning one store path.
      #
      # The basename deliberately matches FlClash's own
      # ~/.config/autostart/FlClash.desktop: per the XDG autostart spec a
      # same-named user entry shadows this system one. FlClash's in-app
      # autostart toggle writes that file with its raw, generation-bound
      # store path (bypassing the wrapper), so keep that toggle off and
      # let this entry manage autostart.
      environment.etc."xdg/autostart/FlClash.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=FlClash
        Comment=FlClash proxy client
        Icon=FlClash
        Exec=/run/current-system/sw/bin/flclash
        Terminal=false
      '';
    })
  ]);
}
