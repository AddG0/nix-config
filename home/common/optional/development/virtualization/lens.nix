{pkgs, ...}: {
  home.packages = with pkgs; [
    lens # Kubernetes GUI
    kubelogin # Azure sign-in for kubectl
  ];
}
