{pkgs, ...}: {
  home.packages = with pkgs; [
    docker-compose
    dive # explores image layers
    lazydocker # Docker TUI
    skopeo # copies images between registries and local storage
    go-containerregistry # provides `crane` and `gcrane`, registry tools like skopeo
    ko # builds Go projects into images
  ];

  programs.zsh.oh-my-zsh.plugins = [
    "docker-compose"
    "docker"
  ];
}
