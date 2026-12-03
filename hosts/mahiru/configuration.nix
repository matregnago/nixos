{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  llm-agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  t3code = llm-agents.t3code;
  t3User = config.users.users.matheus;
in
{
  imports = [
    ./hardware-configuration.nix
    ./tailscale-serve.nix
  ];

  sops = {
    defaultSopsFile = ./secrets.yaml;
    defaultSopsFormat = "yaml";
    age.keyFile = "/home/matheus/.config/sops/age/keys.txt";
    secrets = {
      "pterodactyl/app_key" = {
        owner = config.services.pterodactyl.panel.user;
      };
      "pterodactyl/hashids" = {
        owner = config.services.pterodactyl.panel.user;
      };
      "wings/token" = { };
      "wings/token_id" = { };
      "cloudflared/credentials" = { };
      "hermes/desktop-token" = {
        owner = config.services.hermes-agent.user;
        mode = "0400";
      };
    };
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  networking.hostName = "mahiru";

  networking = {
    useDHCP = false;
    interfaces.eno2 = {
      ipv4.addresses = [
        {
          address = "192.168.1.38";
          prefixLength = 24;
        }
      ];
    };
    defaultGateway = {
      address = "192.168.1.1";
      interface = "eno2";
    };
    firewall = {
      enable = true;
      allowedTCPPorts = [ 22 ];
      interfaces = {
        eno2.allowedTCPPorts = [
          8000
          8081
          18443
        ];
        tailscale0.allowedTCPPorts = [
          3050
          8000
          8081
          18443
        ];
      };
    };
    nameservers = [
      "1.1.1.1"
      "8.8.8.8"
    ];
  };

  time.timeZone = "America/Sao_Paulo";

  users.users.matheus = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "wheel"
      "docker"
      "networkmanager"
    ];
    packages = with pkgs; [
      tree
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIqHKeHT8K+S4mS6lWrN5vE/bFnKvSuiicJ7b3/oblle"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGZnFb36p8boRGFdUU6BayIo4Jf9BX5j2HWk80ftPeEp"
    ];
  };

  environment.systemPackages =
    (with pkgs; [
      stdenv
      ripgrep
      fzf
      jq
      fd
      vim
      wget
      openssl
      git
      direnv
      lsof
      nixfmt
      go
      podman-compose
      (callPackage ../../pkgs/openproject-cli.nix { })
    ])
    ++ [
      t3code
      llm-agents.codex
      llm-agents.claude-code
      llm-agents.antigravity-cli
    ];

  programs.ssh.extraConfig = builtins.readFile ../../modules/ssh-hosts.conf;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  services.caddy = {
    enable = true;
    package = pkgs.frankenphp.override {
      php = config.services.pterodactyl.panel.phpPackage;
    };
    virtualHosts = {
      ":6769".extraConfig = ''
        root * ${config.services.pterodactyl.panel.package}/public
        php_server
      '';
    };
  };

  services.pterodactyl.panel = {
    enable = true;
    enableNginx = false;
    app = {
      keyFile = config.sops.secrets."pterodactyl/app_key".path;
      url = "https://painel.matregnago.com";
    };
    hashids.saltFile = config.sops.secrets."pterodactyl/hashids".path;
    user = "caddy";
    group = "caddy";
    # Banco local autentica via unix socket como o usuario caddy, sem senha
    database.user = "caddy";
  };

  services.pterodactyl.wings = {
    enable = true;
    openFirewall = true;
    settings = {
      uuid = "5da60e9f-cfa9-400a-b578-49c2ae5af176";
      remote = "https://painel.matregnago.com";
    };
    secrets = {
      tokenIdFile = config.sops.secrets."wings/token_id".path;
      tokenFile = config.sops.secrets."wings/token".path;
    };
  };

  virtualisation.docker.enable = true;
  virtualisation.containers.registries.settings.unqualified-search-registries = [ "docker.io" ];
  virtualisation.podman = {
    enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };
  programs.bash = {
    shellAliases = {
      rebuild = "sudo nixos-rebuild switch --flake ~/nixos-config#mahiru";
    };
  };
  services.cloudflared = {
    enable = true;
    tunnels = {
      "fcb4cc63-6176-40ac-92ae-67e89d97146f" = {
        credentialsFile = config.sops.secrets."cloudflared/credentials".path;
        default = "http_status:404";
        ingress = {
          "painel.matregnago.com" = "http://localhost:6769";
          "node.matregnago.com" = "http://localhost:8080";
        };
      };
    };
  };

  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;

    settings = {
      dashboard.public_url = "https://mahiru.quaver-richter.ts.net";
      model = {
        provider = "openai-codex";
        default = "gpt-6.2-sol";
      };
    };

    backend = {
      mode = "serve";
      host = "127.0.0.1";
      port = 9119;
      sessionTokenFile = config.sops.secrets."hermes/desktop-token".path;
    };
  };

  services.tailscale.enable = true;

  systemd.services.t3code = {
    description = "T3 Code server";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    environment = {
      HOME = t3User.home;
      T3CODE_HOME = "${t3User.home}/.t3";
    };

    path = with pkgs; [
      bash
      coreutils
      git
      gh
      nix
      openssh
      ripgrep
      config.services.tailscale.package
    ];

    serviceConfig = {
      User = t3User.name;
      Group = t3User.group;
      WorkingDirectory = t3User.home;
      ExecStart = "${lib.getExe' t3code "t3"} serve --host 127.0.0.1 --port 3773";
      Restart = "on-failure";
      RestartSec = "5s";
      UMask = "0077";
    };
  };

  systemd.services.tailscale-serve-t3code = {
    wants = [ "t3code.service" ];
    after = [ "t3code.service" ];
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  system.stateVersion = "26.05";
}
