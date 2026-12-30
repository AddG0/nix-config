# drydock, a TUI of uncommitted, unpushed and unreleased work across git repos, from source; it shells out to git at runtime.
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  makeWrapper,
  git,
  writableTmpDirAsHomeHook,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "drydock";
  version = "1.4.3";

  src = fetchFromGitHub {
    owner = "yetidevworks";
    repo = "drydock";
    rev = "v${finalAttrs.version}";
    hash = "sha256-k4+g8NM7X2QYl8qkugE6lKbO29FePQs3gBJNYjcpsCQ=";
  };

  cargoHash = "sha256-anSf7pH7M6io1egH4gQ0D/9YQby/4XM/Ei02Ak9819E=";

  nativeBuildInputs = [makeWrapper];

  # Tests build throwaway repos with `git init` and read config from $HOME.
  nativeCheckInputs = [git writableTmpDirAsHomeHook];

  # inotify events never arrive inside the build sandbox.
  checkFlags = ["--skip=watch::tests::a_real_edit_reaches_the_callback"];

  # Shells out to git rather than linking libgit2.
  postInstall = ''
    wrapProgram $out/bin/drydock --suffix PATH : ${lib.makeBinPath [git]}
  '';

  meta = {
    description = "Live TUI dashboard of uncommitted, unpushed and unreleased work across many git repos";
    homepage = "https://github.com/yetidevworks/drydock";
    license = lib.licenses.mit;
    mainProgram = "drydock";
  };
})
