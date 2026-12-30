# checks/configurations.nix - Eval guards for outputs `nix flake check` doesn't evaluate on its own.
# Each forces a drvPath (builtins.seq, never built), so any system can check every platform's configs.
{
  self,
  inputs,
  lib,
  ...
}: let
  # Downstream flakes extend base; they must get our customPkgs, pkgs.addg, lib.custom and exported options.
  baseExtended = self.nixosConfigurations.base.extendModules {
    modules = [
      ({
        lib,
        pkgs,
        customPkgs,
        ...
      }: {
        assertions = [
          {
            assertion = lib ? custom;
            message = "base extenders must receive lib.custom";
          }
        ];
        environment.systemPackages = [customPkgs.gwq pkgs.addg.gwq];
        programs.wifiman-desktop.enable = true;
      })
      ({config, ...}: {
        home-manager.users.${config.hostSpec.primaryUsername}.imports = [
          ({customPkgs, ...}: {home.packages = [customPkgs.themes.cursors.vimix-cursors];})
        ];
      })
    ];
  };

  # Importers get only a stock nixpkgs lib and no specialArgs.
  stockLibImporter = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.default
      {
        nixpkgs.hostPlatform = "x86_64-linux";
        boot.loader.grub.enable = false;
        fileSystems."/" = {
          device = "/dev/null";
          fsType = "ext4";
        };
        system.stateVersion = "26.05";
        hostSpec = {
          primaryUsername = "importer";
          userFullName = "Importer";
          handle = "importer";
          email = {};
          githubEmail = "importer@example.com";
          hostName = "importer";
          domain = "example.com";
          hostPlatform = "x86_64-linux";
        };
      }
    ];
  };

  # A host as `just bootstrap` writes it, with the hardware it would fetch from the target stubbed.
  bootstrappedHost = modules:
    inputs.nixpkgs.lib.nixosSystem {
      specialArgs = import ../hosts/nixos-special-args.nix inputs;
      modules =
        [
          ../hosts/common/core
          ../scripts/bootstrap/scaffold/host
          ({config, ...}: {
            assertions = [
              {
                assertion = config.networking.hostName == "host";
                message = "a bootstrapped host takes its hostName from its folder; got ${config.networking.hostName}";
              }
            ];
          })
        ]
        ++ modules;
    };
  # The disko template as `just bootstrap` fills it in for the chosen common/disks layout.
  bootstrappedDisko = layout: rootIsEncrypted:
    bootstrappedHost [
      (builtins.toFile "disko.nix" (builtins.replaceStrings ["@LAYOUT@"] [layout] (builtins.readFile ../scripts/bootstrap/scaffold/disko.nix)))
      {
        hardware.facter = {
          reportPath = lib.mkForce null;
          report = {
            version = 1;
            system = "x86_64-linux";
          };
        };
      }
      ({config, ...}: {
        assertions = [
          {
            assertion = (config.fileSystems."/".device == "/dev/mapper/crypted" && config.boot.initrd.luks.devices ? crypted) == rootIsEncrypted;
            message = "the ${layout} disko template must ${lib.optionalString (!rootIsEncrypted) "not "}mount / from a LUKS device unlocked in initrd; got ${config.fileSystems."/".device}";
          }
        ];
      })
    ];
  bootstrappedExisting = bootstrappedHost [
    {
      fileSystems = {
        "/" = {
          device = "/dev/disk/by-uuid/00000000-0000-0000-0000-000000000000";
          fsType = "btrfs";
        };
        "/boot" = {
          device = "/dev/disk/by-uuid/0000-0000";
          fsType = "vfat";
        };
      };
    }
  ];

  # nix-darwin runs only its fixed script names; a script under any other name is silently dropped.
  activationScriptsAllRun = name: c: let
    scripts = c.config.system.activationScripts;
    full = builtins.unsafeDiscardStringContext scripts.script.text;
    # replaceStrings, not hasInfix: regex matching overflows the stack on a script this long.
    inScript = s: builtins.replaceStrings [(builtins.unsafeDiscardStringContext s.text)] [""] full != full;
    dropped = lib.attrNames (lib.filterAttrs (n: s: n != "script" && s.text != "" && !(inScript s)) scripts);
  in
    lib.throwIf (dropped != []) "darwin ${name}: nix-darwin never runs system.activationScripts.{${lib.concatStringsSep "," dropped}}; move the text into preActivation, extraActivation or postActivation" c.config.system.build.toplevel;
in {
  perSystem = {pkgs, ...}: let
    guard = name: drv: pkgs.runCommandLocal name {forced = builtins.seq drv.drvPath "ok";} "touch $out";
    guards = prefix: f: configs: lib.mapAttrs' (n: c: lib.nameValuePair "${prefix}-${n}-evals" (guard "${prefix}-${n}-evals" (f c))) configs;
  in {
    checks =
      guards "home" (c: c.activationPackage) self.homeConfigurations
      // lib.mapAttrs' (n: c: lib.nameValuePair "darwin-${n}-evals" (guard "darwin-${n}-evals" (activationScriptsAllRun n c))) self.darwinConfigurations
      // {
        base-extension-evals = guard "base-extension-evals" baseExtended.config.system.build.toplevel;
        exported-modules-stock-lib-evals = guard "exported-modules-stock-lib-evals" stockLibImporter.config.system.build.toplevel;
        bootstrap-disko-template-evals = guard "bootstrap-disko-template-evals" (bootstrappedDisko "luks-btrfs" true).config.system.build.toplevel;
        bootstrap-plain-disko-template-evals = guard "bootstrap-plain-disko-template-evals" (bootstrappedDisko "btrfs" false).config.system.build.toplevel;
        bootstrap-existing-template-evals = guard "bootstrap-existing-template-evals" bootstrappedExisting.config.system.build.toplevel;
      };
  };
}
