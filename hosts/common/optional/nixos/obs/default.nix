{
  config,
  pkgs,
  ...
}: {
  imports = [./virtual-camera.nix];

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      # The plugin turns on its CUDA provider when the onnxruntime it links has one; pkgsCuda's is on cache.nixos-cuda.org.
      (
        if config.hardware.nvidia.enabled
        then obs-backgroundremoval.override {onnxruntime = pkgs.pkgsCuda.onnxruntime;}
        else obs-backgroundremoval
      )
      obs-pipewire-audio-capture
      obs-command-source
    ];
  };
}
