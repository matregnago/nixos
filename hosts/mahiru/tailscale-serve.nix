{ config, lib, ... }:

let
  tailscale = lib.getExe config.services.tailscale.package;

  endpoints = {
    hermes = {
      flag = "--https=443";
      target = "http://127.0.0.1:9119";
    };
    t3code = {
      flag = "--https=8443";
      target = "http://127.0.0.1:3773";
    };
  };
in
{
  systemd.services = lib.mapAttrs' (
    name: endpoint:
    lib.nameValuePair "tailscale-serve-${name}" {
      description = "Tailscale Serve: ${name}";

      wantedBy = [ "multi-user.target" ];
      requires = [ "tailscaled.service" ];
      after = [
        "tailscaled.service"
        "tailscaled-autoconnect.service"
        "tailscaled-set.service"
      ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "5s";

        ExecStart = "${tailscale} serve --bg --yes ${endpoint.flag} ${endpoint.target}";
        ExecStop = "${tailscale} serve --yes ${endpoint.flag} off";
      };
    }
  ) endpoints;
}
