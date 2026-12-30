# klnav: tail matching pods with stern into lnav (log viewer), one toggleable file per container; logic in klnav.sh.
{
  symlinkJoin,
  writeShellApplication,
  runCommand,
  stern,
  lnav,
  gawk,
  coreutils,
  procps,
  gnused,
}: let
  script = writeShellApplication {
    name = "klnav";
    runtimeInputs = [stern lnav gawk coreutils procps];
    text = builtins.readFile ./klnav.sh;
  };

  # stern's cobra completion renamed to _klnav and pinned to the real `stern __complete`, which would otherwise re-enter klnav.
  zshCompletion = runCommand "klnav-zsh-completion" {} ''
    mkdir -p $out/share/zsh/site-functions
    ${stern}/bin/stern --completion zsh \
      | ${gnused}/bin/sed \
          -e 's/_stern/_klnav/g' \
          -e 's/\bstern\b/klnav/g' \
          -e 's/\''${words\[1\]} __complete/stern __complete/' \
      > $out/share/zsh/site-functions/_klnav
  '';
in
  symlinkJoin {
    name = "klnav";
    paths = [script zshCompletion];
  }
