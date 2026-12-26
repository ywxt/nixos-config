{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.services.tailscale-client = {
    secretsFile = lib.mkOption {
      type = lib.types.path;
      description = "SOPS file containing Tailscale SSH settings.";
    };
  };

  config = {
    virtualisation.oci-containers = {
      backend = "docker";
      containers.tailscale = {
        # Official stable 1.104.7. Keep the device identity across rebuilds.
        image = "tailscale/tailscale@sha256:72c1e19e0aedca96b8533bbb0b4368564410ff20b17e53b804eb6c1f04a31be4";
        # Only pull the pinned image when it is absent locally. The generated
        # systemd unit does not fetch it again on an unchanged rebuild.
        pull = "missing";
        # Authentication is manual browser login. With no TS_AUTHKEY, the
        # container prints a login URL on first start. TS_AUTH_ONCE keeps the
        # resulting identity in the persistent volume and avoids reauth later.
        volumes = [ "${config.networking.hostName}-tailscale:/var/lib/tailscale" ];
        environment = {
          TS_HOSTNAME = config.networking.hostName;
          TS_STATE_DIR = "/var/lib/tailscale";
          TS_SOCKET = "/var/run/tailscale/tailscaled.sock";
          TS_USERSPACE = "true";
          TS_AUTH_ONCE = "true";
          TS_EXTRA_ARGS = "--shields-up";
        };
      };
    };

    programs.ssh.extraConfig = ''
      Match localuser ${config.local.primaryUser}
        Include /run/secrets/rendered/tailscale-ssh.conf
      Host *
    '';

    sops = {
      secrets = builtins.listToAttrs (
        map
          (field: {
            name = "tailscale/${field}";
            value.sopsFile = config.services.tailscale-client.secretsFile;
          })
          [
            "hostname"
            "address"
            "user"
          ]
      );

      templates."tailscale-ssh.conf" = {
        owner = config.local.primaryUser;
        mode = "0400";
        content = ''
          Host ${config.sops.placeholder."tailscale/hostname"}
            HostName ${config.sops.placeholder."tailscale/address"}
            User ${config.sops.placeholder."tailscale/user"}
            ProxyCommand ${pkgs.docker}/bin/docker exec -i tailscale tailscale nc %h %p
        '';
      };
    };
  };
}
