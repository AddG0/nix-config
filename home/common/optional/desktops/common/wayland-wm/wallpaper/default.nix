# Wallpaper backend (wpaperd): ~/Pictures/Wallpapers/<monitor or output>/ per output, default/ for the rest; OLED outputs belong to wallpaper-guard.nix.
# Images come from `wallpapers.images` or are dropped in by hand; list outputs with `hyprctl monitors -j | jq -r '.[].name'`.
{
  config,
  lib,
  pkgs,
  customPkgs,
  ...
}: let
  homeDir = config.home.homeDirectory;
  baseDir = "${homeDir}/Pictures/Wallpapers";
  defaultFolderName = "default";
  defaultDir = "${baseDir}/${defaultFolderName}";
  thumbsCache = "${homeDir}/.cache/wallpaper-picker/thumbs";

  oledOutputs = map (m: m.output) (lib.filter (m: m.oled) config.display.monitors);

  monitorByFriendlyName = lib.listToAttrs (map (m: {
    inherit (m) name;
    value = m;
  }) (lib.filter (m: m.enabled && !m.oled) config.display.monitors));

  # Authoritative on the first build, before home.file has materialised them.
  declaredFolders = lib.filter (
    n: n != defaultFolderName && config.wallpapers.images.${n} != {}
  ) (lib.attrNames config.wallpapers.images);

  # Read at eval time, so a new folder needs a rebuild; new files inside one don't.
  diskFolders =
    if builtins.pathExists baseDir
    then
      lib.filter (
        n:
          n
          != defaultFolderName
          && (builtins.readDir baseDir).${n} == "directory"
      ) (builtins.attrNames (builtins.readDir baseDir))
    else [];

  # Effective per-monitor folders: union, deduped, declared-wins-on-conflict.
  existingFolders = lib.unique (declaredFolders ++ diskFolders);

  folderToOutput = folder:
    if lib.hasAttr folder monitorByFriendlyName
    then monitorByFriendlyName.${folder}.output
    else folder;

  pathForFolder = folder: "${baseDir}/${folder}";

  folderEntries =
    lib.concatMap (folder: let
      output = folderToOutput folder;
    in
      if lib.elem output oledOutputs
      then []
      else [
        {
          name = output;
          value = {
            path = pathForFolder folder;
            duration = "30m";
            sorting = "random";
          };
        }
      ])
    existingFolders;

  monitorSettings = lib.listToAttrs folderEntries;

  # The marker records the last-seeded stylix image so a theme change re-seeds but a user's deletion sticks; delete it to force a re-seed.
  seedScriptText = lib.optionalString (config.wallpapers.defaultSeed.enable && config.stylix.image != null) ''
    mkdir -p ${lib.escapeShellArg defaultDir}
    marker=${lib.escapeShellArg "${defaultDir}/.stylix-seeded"}
    file=${lib.escapeShellArg "${defaultDir}/_stylix-default.png"}
    current=${lib.escapeShellArg config.stylix.image}
    if [ ! -e "$marker" ]; then
      ln -sfn "$current" "$file"
      printf '%s\n' "$current" > "$marker"
    elif [ -e "$file" ] && [ "$(cat "$marker")" != "$current" ]; then
      ln -sfn "$current" "$file"
      printf '%s\n' "$current" > "$marker"
    fi
  '';

  # Thumbs keep the source filename so the picker can map a click back to the original.
  thumbFolders = lib.unique (existingFolders ++ [defaultFolderName]);

  thumbScriptText =
    lib.concatMapStringsSep "\n" (folder: let
      src = "${baseDir}/${folder}";
      dst = "${thumbsCache}/${folder}";
    in ''
      if [ -d ${lib.escapeShellArg src} ]; then
        mkdir -p ${lib.escapeShellArg dst}
        for f in ${lib.escapeShellArg dst}/*; do
          [ -e "$f" ] || continue
          base=$(basename "$f")
          if [ ! -e ${lib.escapeShellArg src}/"$base" ]; then
            rm -f "$f"
          fi
        done
        for f in ${lib.escapeShellArg src}/*; do
          [ -f "$f" ] || continue
          base=$(basename "$f")
          out=${lib.escapeShellArg dst}/"$base"
          if [ ! -e "$out" ] || [ "$f" -nt "$out" ]; then
            # Renamed into place, so the picker's live folder watch never shows a half-written file.
            magick "$f" -resize "x400>" -quality 80 ${lib.escapeShellArg dst}/".$base"
            mv ${lib.escapeShellArg dst}/".$base" "$out"
          fi
        done
      fi
    '')
    thumbFolders;

  seedPkg = pkgs.writeShellApplication {
    name = "wpaperd-seed";
    runtimeInputs = [pkgs.coreutils];
    text = seedScriptText;
  };

  thumbsPkg = pkgs.writeShellApplication {
    name = "wallpaper-thumbs";
    runtimeInputs = with pkgs; [imagemagick coreutils];
    text = thumbScriptText;
  };

  # The picker shows thumbs from `display` and hands `apply` to wpaperctl.
  pickerFolderMap = builtins.listToAttrs (map (folder: {
      name = folderToOutput folder;
      value = {
        display = "${thumbsCache}/${folder}";
        apply = pathForFolder folder;
      };
    })
    existingFolders);

  # For outputs missing from pickerFolderMap, e.g. a laptop's transient HDMI display.
  pickerDefaults = {
    display = "${thumbsCache}/${defaultFolderName}";
    apply = "${baseDir}/${defaultFolderName}";
  };

  c = config.lib.stylix.colors.withHashtag;

  pickerLauncher = pkgs.writeShellApplication {
    name = "wallpaper-picker-launch";
    runtimeInputs = with pkgs; [customPkgs.wallpaper-picker util-linux];
    text = ''
      export WP_FOLDERS=${lib.escapeShellArg (builtins.toJSON pickerFolderMap)}
      export WP_DEFAULTS=${lib.escapeShellArg (builtins.toJSON pickerDefaults)}
      export WP_OLED_OUTPUTS=${lib.escapeShellArg (builtins.toJSON oledOutputs)}
      export WP_BG=${lib.escapeShellArg c.base00}
      export WP_FG=${lib.escapeShellArg c.base05}
      export WP_BORDER=${lib.escapeShellArg c.base03}

      # Singleton via flock: spamming SUPER+W only ever opens one picker.
      # -n = non-blocking; flock exits with code 1 silently if another
      # instance is already holding the lock. The lock is released when
      # this process (and thus the exec'd picker) exits.
      LOCK="''${XDG_RUNTIME_DIR:-/tmp}/wallpaper-picker.lock"
      exec flock -n "$LOCK" wallpaper-picker "$@"
    '';
  };
in {
  imports = [./_hyprland.nix ./_niri.nix];

  options.wallpapers = {
    picker = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      internal = true;
      description = "Launcher for the wallpaper picker, for compositor binds.";
    };

    defaultSeed.enable = lib.mkOption {
      type = lib.types.bool;
      default = config.wallpapers.images.default or {} == {};
      defaultText = lib.literalExpression ''wallpapers.images.default == {}'';
      description = ''
        Seed the default wallpaper folder with a symlink to the stylix
        image. Auto-disabled when `wallpapers.images.default` is non-empty
        (the declarative set replaces the seed).
      '';
    };

    images = lib.mkOption {
      type = lib.types.attrsOf (lib.types.attrsOf (lib.types.either lib.types.path lib.types.package));
      default = {};
      example = lib.literalExpression ''
        {
          default = {
            "wallhaven-1kv693.jpg" = pkgs.fetchurl { url = "..."; hash = "..."; };
          };
          left = { "city.png" = ./city.png; };
        }
      '';
      description = ''
        Wallpapers to declaratively install. Keyed by folder name (which
        matches a monitor's friendly `name` or `default` for the catch-all).
        Each entry maps `"<filename>" = <source>` and becomes a symlink at
        ~/Pictures/Wallpapers/<folder>/<filename>.
      '';
    };
  };

  config = {
    services.wpaperd.enable = true;
    wallpapers.picker = pickerLauncher;

    # Stylix enables hyprpaper at the same priority, so this needs mkForce.
    stylix.targets.hyprpaper.enable = lib.mkForce false;
    # Stylix's Hyprland target turns hyprpaper on too, which drew a second wallpaper under wpaperd.
    stylix.targets.hyprland.hyprpaper.enable = false;

    systemd.user.services = {
      # Only the seed gates wpaperd: in HM activation it would race wpaperd's X-Restart-Triggers restart.
      wpaperd.Service.ExecStartPre = "${lib.getExe seedPkg}";

      # Picker thumbnails, off the wallpaper's start path; a host with no thumb cache resizes every image.
      wallpaper-thumbs = {
        Unit = {
          Description = "Wallpaper picker thumbnails";
          After = ["wpaperd.service"];
          PartOf = config.systemd.user.services.wpaperd.Unit.PartOf;
        };
        Service = {
          Type = "oneshot";
          ExecStart = lib.getExe thumbsPkg;
          Nice = 19;
          IOSchedulingClass = "idle";
        };
        # Not the session target: a target orders itself after what it wants, which cycles with wpaperd's After=target.
        Install.WantedBy = ["wpaperd.service"];
      };
    };

    # A manual reload also re-seeds the default and refreshes the thumbnails.
    desktop.session.reload.commands.wpaperd = "systemctl --user try-restart wpaperd.service; systemctl --user start wallpaper-thumbs.service";

    services.wpaperd.settings =
      monitorSettings
      // {
        any = {
          path = lib.mkForce defaultDir;
          duration = "30m";
          sorting = "random";
        };
      };

    home.file = lib.listToAttrs (
      lib.concatLists (
        lib.mapAttrsToList (
          folder: files:
            lib.mapAttrsToList (filename: source: {
              name = "Pictures/Wallpapers/${folder}/${filename}";
              value.source = source;
            })
            files
        )
        config.wallpapers.images
      )
    );
  };
}
