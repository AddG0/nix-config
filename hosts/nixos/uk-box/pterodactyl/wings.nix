# Wings, the Pterodactyl daemon that runs the game servers the panel manages.
{config, ...}: {
  services.pterodactyl.wings = {
    enable = true;
    hostName = "wings-eu.${config.hostSpec.domain}";
    acmeHost = config.hostSpec.domain;
    # ARK maps share obelisk transfers through this folder via a panel Mount
    allowedMounts = ["/var/lib/ark-cluster"];
    settings = {
      api = {
        ssl.enabled = false;
        port = 8080;
      };
      remote = config.services.pterodactyl.panel.url;
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/ark-cluster 0750 ${config.services.pterodactyl.wings.user} ${config.services.pterodactyl.wings.group} -"
  ];

  networking.firewall = {
    # SFTP 2022, Minecraft 25565-70, voice chat 24454-56, Satisfactory 7777-79/8888-90, ARK 7790-95 (game and raw port per map) and 27015-17 (query).
    allowedTCPPorts = [2022 25565 25566 25567 25568 25569 25570 24454 24455 24456 7777 7778 7779 8888 8889 8890];
    allowedUDPPorts = [7777 7778 7779 7790 7791 7792 7793 7794 7795 27015 27016 27017];
  };
}
