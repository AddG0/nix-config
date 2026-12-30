{lib, ...}: {
  imports = lib.flatten [
    lib.custom.suites.development.home
    lib.custom.suites.ai.home

    (with lib.custom.optional.home; [browsers.zen comms.discord comms.slack ghostty helper-scripts tools.obsidian])

    (with lib.custom.optional.home.development; [
      ai.ai-proxy
      aws
      gcloud
      grpc
      ide.jetbrains-remote
      ide.vscode-server
      postman
      terraform
      tilt
      virtualization.kubernetes
      virtualization.lens
    ])
    (with lib.custom.optional.home.secrets; [ai buf sops elevenlabs])
    (with lib.custom.optional.primary.development; [node])

    (with lib.custom.optional.home; [helper-scripts])
    (with lib.custom.optional.home.secrets; [sops])
    (with lib.custom.optional.home.services; [colima ollama])
    (with lib.custom.optional.home.media; [
      spicetify
    ])
    (with lib.custom.optional.primary; [stylix work])
    (with lib.custom.optional.primary.secrets; [kubeconfig onepassword-ssh])
  ];

  # Headless: no console login, so there is no gui/<uid> domain to bootstrap into.
  launchd.agents.colima-default.domain = "user";
  launchd.agents.ollama.domain = "user";

  services.ollama.host = "0.0.0.0";
}
