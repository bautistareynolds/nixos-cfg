# OpenCode's desktop app, upstream's .deb in an FHS env. From 2.6.0 it is native
# Rust (Rune) instead of Electron; nixpkgs 26.05 still has the Electron one. To
# update: bump version and replace the hash (SHA256SUMS in the release).
# Drop once stable has 2.6 or later.
{
  appimageTools,
  buildFHSEnv,
  dpkg,
  fetchurl,
  runCommand,
}:
let
  pname = "opencode-desktop";
  version = "2.6.7";
  src = fetchurl {
    url = "https://github.com/anomalyco/opencode/releases/download/v${version}/opencode-desktop-linux-amd64.deb";
    hash = "sha256-8yjzycZlOgNwX14uuWLpgZgYPzMggWq+EzzZyLlLDQ4=";
  };
  contents = runCommand "${pname}-${version}-contents" { nativeBuildInputs = [ dpkg ]; } ''
    dpkg-deb -x ${src} $out
  '';
in
buildFHSEnv (
  appimageTools.defaultFhsEnvArgs
  // {
    inherit pname version;
    runScript = "${contents}/usr/bin/opencode";
    extraInstallCommands = ''
      install -Dm444 ${contents}/usr/share/applications/ai.opencode.desktop.desktop -t $out/share/applications
      substituteInPlace $out/share/applications/ai.opencode.desktop.desktop \
        --replace-fail "Exec=/usr/bin/opencode" "Exec=opencode-desktop"
      cp -r ${contents}/usr/share/icons $out/share/
    '';
  }
)
