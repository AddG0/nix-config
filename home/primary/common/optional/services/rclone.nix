{config, ...}: let
  homeDir = config.home.homeDirectory;

  commonOptions = {
    vfs-cache-max-age = "24h";
    vfs-read-chunk-size = "64M";
    buffer-size = "32M";
  };

  driveOptions =
    commonOptions
    // {
      drive-export-formats = "docx,xlsx,pptx";
    };
in {
  # Google Drive as a folder. Mounts only; remotes live in rclone's own config (`just setup rclone`).
  services.rcloneMounts = {
    enable = true;
    remotes = {
      AddG.mounts."" = {
        mountPoint = "${homeDir}/cloud/AddG";
        options = driveOptions;
      };
    };
  };
}
