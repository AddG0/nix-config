{
  description = "Add's nix configuration for both NixOS & macOS";

  inputs = {
    #################### Official NixOS and HM Package Sources ####################

    flake-parts.url = "github:hercules-ci/flake-parts";

    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:lnl7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hardware.url = "github:nixos/nixos-hardware";
    home-manager = {
      # url = "github:nix-community/home-manager/release-25.11";
      #inputs.nixpkgs.follows = "nixpkgs-stable";
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew = {
      url = "github:zhaofengli-wip/nix-homebrew";
    };

    # No nixpkgs follow: Determinate caches its Nix only against its own pinned nixpkgs.
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";

    #################### Utilities ####################

    # Declarative partitioning and formatting
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Its nixpkgs and home-manager inputs are dev-only.
    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "";
      inputs.home-manager.follows = "";
    };

    # makeHive must match the colmena CLI, which comes from nixpkgs.
    colmena = {
      url = "github:nix-community/colmena/v0.5.0";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.stable.follows = "nixpkgs-stable";
    };

    # Secrets management. See ./docs/secretsmgmt.md
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvirt = {
      url = "https://flakehub.com/f/AshleyYakeley/NixVirt/*.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vscode-server = {
      url = "github:nix-community/nixos-vscode-server";
      inputs.flake-parts.follows = "flake-parts";
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-jetbrains-plugins = {
      url = "github:nix-community/nix-jetbrains-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ghostty = {
      url = "github:ghostty-org/ghostty";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "git+https://gitlab.com/rycee/nur-expressions.git?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.follows = "rust-overlay";
    };

    # vim4LMFQR!
    nixvim = {
      url = "github:nix-community/nixvim";
      # Intentionally NOT following nixpkgs: nixvim is tested against its own
      # pinned nixpkgs revision; overriding it causes "<pkg> cannot be found
      # in pkgs". See nixvim install docs / FAQ.
      inputs.flake-parts.follows = "flake-parts";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nixos-shell = {
      url = "github:Mic92/nixos-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-unit = {
      url = "github:nix-community/nix-unit/b3d16367c54621fd073aa8c1dd510042f771f624";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nur-ataraxiasjel = {
      url = "github:AtaraxiaSjel/nur";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    nixpkgs-update = {
      url = "github:nix-community/nixpkgs-update";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    github-gitignore-templates = {
      url = "github:github/gitignore";
      flake = false;
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-reshade = {
      url = "github:LovingMelody/nix-reshade";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    # Jovian-NixOS — we only use its decky-loader module.
    jovian = {
      url = "github:Jovian-Experiments/Jovian-NixOS";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    asus-numberpad-driver = {
      url = "github:asus-linux-drivers/asus-numberpad-driver";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # MT7927 (Filogic 380) Wi-Fi 7 driver patches + firmware, for demon's X870E
    # Hero; consumed by hosts/nixos/demon/mt7927.nix.
    mt7927-driver = {
      url = "github:jetm/mediatek-mt7927-dkms/05614ebc5dec99daef52098ab25b18d53473a936";
      flake = false;
    };

    # CachyOS kernel - optimized for desktop performance
    nix-cachyos-kernel = {
      # Not following our nixpkgs: its own pin is what the binary cache was built against.
      url = "github:xddxdd/nix-cachyos-kernel/release";
    };

    #################### Desktop Environments ####################

    # hy3 plugin. Deliberately NOT following our nixpkgs: hy3 pins the exact
    # Hyprland commit it was built against, and we overlay pkgs.hyprland to
    # match it (see overlays/default.nix). Keeping hy3's own hyprland/nixpkgs
    # also lets us pull both from hyprland.cachix.org instead of compiling.
    #
    # Pinned to the 0.56.0.1 tag: hy3 main ("fixup: chase git") builds against
    # Hyprland git, where Window.hpp moved to desktop/view/window/, but its own
    # lock still points at 0.56.0 — so main does not compile as a flake.
    hy3.url = "github:outfoxxed/hy3/42b7ed8fd9aefd3f36e5f617afd5071245c67853";

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-stable.follows = "nixpkgs-stable";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    silent-sddm = {
      url = "github:uiriansan/SilentSDDM";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    walker = {
      url = "github:abenz1267/walker";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wayscriber = {
      url = "github:devmobasa/wayscriber";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.follows = "rust-overlay";
    };

    #################### Theming ####################

    stylix = {
      url = "github:danth/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Add base16.nix, base16 schemes and
    # zathura and vim templates to the flake inputs.
    base16.url = "github:SenchoPens/base16.nix";

    tt-schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };

    base16-zathura = {
      url = "github:haozeke/base16-zathura";
      flake = false;
    };

    base16-vim = {
      url = "github:tinted-theming/base16-vim";
      flake = false;
    };

    #################### AI / Claude Code Sources ####################

    claude-plugins-official = {
      url = "github:anthropics/claude-plugins-official";
      flake = false;
    };

    claude-code-skills-collection = {
      url = "github:lyndonkl/claude";
      flake = false;
    };

    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };

    archify = {
      url = "github:tt-a1i/archify";
      flake = false;
    };

    context-engineering-kit = {
      url = "github:NeoLabHQ/context-engineering-kit";
      flake = false;
    };

    #################### Personal Repositories ####################

    # Private secrets repo.  See ./docs/secretsmgmt.md
    nix-secrets = {
      # url = "path:/home/addg/Projects/code/github.com/AddG0/nix-secrets";
      url = "git+ssh://git@github.com/addg0/nix-secrets.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    pterodactyl-addons = {
      url = "git+ssh://git@github.com/addg0/pterodactyl-addons.git?ref=main";
      flake = false;
    };

    lumenboard-player = {
      url = "git+ssh://git@github.com/addg0/lumenboard-player.git?ref=tmp";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    dev-cloud = {
      url = "git+ssh://git@gitlab.com/addg09/projects/dev-cloud/control-plane.git";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    ks-agent = {
      url = "git+ssh://git@gitlab.com/addg09/projects/ai-assistant/ks-agent.git";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
        rust-overlay.follows = "rust-overlay";
      };
    };

    ai-toolkit = {
      url = "git+ssh://git@github.com/addg0/ai-toolkit.git";
      # url = "path:/home/addg/Projects/code/github.com/AddG0/ai-toolkit";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      # Its dependency tree pins its own nixpkgs copies; share ours instead.
      inputs.bun2nix.inputs.nixpkgs.follows = "nixpkgs";
      inputs.nix-secrets.inputs.pre-commit-hooks.inputs.nixpkgs.follows = "nixpkgs";
      inputs.ai-eng-framework.inputs.bun2nix.inputs.nixpkgs.follows = "nixpkgs";
      inputs.ai-eng-framework.inputs.platform-nix.inputs.nixpkgs-stable.follows = "nixpkgs-stable";
      inputs.ai-eng-framework.inputs.platform-nix.inputs.nixpkgs-unstable.follows = "nixpkgs-unstable";
      inputs.shq-env.inputs.platform-nix.inputs.nixpkgs-stable.follows = "nixpkgs-stable";
      inputs.shq-env.inputs.platform-nix.inputs.nixpkgs-unstable.follows = "nixpkgs-unstable";
      inputs.shq-env.inputs.rust-overlay.follows = "rust-overlay";
    };

    # BakkesMod for Rocket League
    bakkesmod-nix = {
      url = "github:AddG0/bakkesmod-nix";
      # url = "path:/home/addg/Projects/code/github.com/AddG0/bakkesmod-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    # Nitrox - Subnautica multiplayer
    nitrox-nix = {
      url = "git+ssh://git@github.com/AddG0/nitrox-nix";
      # url = "path:/home/addg/Projects/code/github.com/AddG0/nitrox-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    # AWS VPN Client
    awsvpnclient-nix = {
      url = "github:AddG0/awsvpnclient-nix";
      # url = "path:/home/addg/Projects/code/github.com/AddG0/awsvpnclient-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    queued-build-hook = {
      url = "github:AddG0/queued-build-hook";
      # url = "path:/home/addg/Projects/code/github.com/AddG0/queued-build-hook";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.rust-overlay.follows = "rust-overlay";
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux" "aarch64-darwin"];

      imports = [
        inputs.home-manager.flakeModules.home-manager
        ./lib/flake-module.nix
        ./overlays/flake-module.nix
        ./pkgs/flake-module.nix
        ./modules/flake-module.nix
        ./home/flake-module.nix
        ./hosts/flake-module.nix
        ./deployment/flake-module.nix
        ./checks/flake-module.nix
      ];

      perSystem = {
        pkgs,
        config,
        ...
      }: {
        # Development shell
        devShells = import ./shell.nix {
          inherit pkgs;
          inherit (config) checks;
        };
      };
    };
}
