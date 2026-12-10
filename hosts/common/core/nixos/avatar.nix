{
  lib,
  config,
  ...
}: let
  username = config.hostSpec.primaryUsername;
  avatarsDir = lib.custom.relativeToRoot "assets/avatars";
  defaultAvatar = "${avatarsDir}/${username}.jpg";

  # Keyed by `date +%m`; a month whose image is missing falls back to the default.
  seasonalAvatars = lib.filterAttrs (_: builtins.pathExists) {
    "10" = "${avatarsDir}/${username}-halloween.png";
    "12" = "${avatarsDir}/${username}-christmas.png";
  };
in {
  # AccountsService icon, shown by SDDM and Plasma.
  system.activationScripts.setUserAvatar = lib.mkIf (builtins.pathExists defaultAvatar) (lib.stringAfter ["users"] ''
    mkdir -p /var/lib/AccountsService/icons
    case "$(date +%m)" in
      ${lib.concatMapAttrsStringSep "\n  " (month: avatar: "${month}) avatar=${avatar} ;;") seasonalAvatars}
      *) avatar=${defaultAvatar} ;;
    esac
    cp "$avatar" /var/lib/AccountsService/icons/${username}
  '');
}
