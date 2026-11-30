{
  description = "this flake sucks lol";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-doom-emacs-unstraightened = {
      url = "github:marienz/nix-doom-emacs-unstraightened";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helium = {
      url = "github:schembriaiden/helium-browser-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
    codex-cli-nix = {
      url = "github:sadjow/codex-cli-nix";
    };
    pterodactyl = {
      url = "github:PadowYT2/pterodactyl.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hermes-agent.url = "github:NousResearch/hermes-agent";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      noctalia,
      spicetify-nix,
      nix-doom-emacs-unstraightened,
      rust-overlay,
      helium,
      pterodactyl,
      hermes-agent,
      sops-nix,
      ...
    }@inputs:
    let
      mkHomeManager = username: {
        imports = [ home-manager.nixosModules.home-manager ];

        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = { inherit inputs; };
        home-manager.users."${username}" = {
          imports = [
            noctalia.homeModules.default
            spicetify-nix.homeManagerModules.spicetify
            nix-doom-emacs-unstraightened.homeModule
            hermes-agent.homeManagerModules.default
            ./modules/home.nix
          ];
        };
        nixpkgs.overlays = [ rust-overlay.overlays.default ];
      };
    in
    {
      nixosConfigurations.lain = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/lain/configuration.nix
          sops-nix.nixosModules.sops
          (mkHomeManager "matheus")
        ];
      };

      nixosConfigurations.kaori = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/kaori/configuration.nix
          sops-nix.nixosModules.sops
          (mkHomeManager "matheus")
        ];
      };
      nixosConfigurations.mahiru = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/mahiru/configuration.nix
          sops-nix.nixosModules.sops
          pterodactyl.nixosModules.default
          hermes-agent.nixosModules.default
          { nixpkgs.overlays = [ pterodactyl.overlays.default ]; }
        ];
      };
    };
}
