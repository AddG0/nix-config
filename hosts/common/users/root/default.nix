{
  pkgs,
  config,
  ...
}: let
  inherit (config) hostSpec;
in {
  # root's ssh key are mainly used for remote deployment, and some other specific ops
  users.users.root = {
    shell = pkgs.zsh;
    inherit (config.users.users.${hostSpec.primaryUsername}) hashedPasswordFile;
    inherit (config.users.users.${hostSpec.primaryUsername}) hashedPassword;
    openssh.authorizedKeys.keys = config.users.users.${hostSpec.primaryUsername}.openssh.authorizedKeys.keys; # root's ssh keys are mainly used for remote deployment.
  };
}
