# eigenwallet (BTC -> XMR atomic swaps), upstream's signed AppImage.
# nixpkgs lags a major version behind, and for swap software the client should
# match what the makers run. To update: bump version, then check the signature
# (key 0518 460F EBEC 1DA1 4A15 5A7B 44AE 6F0B 166A AD5A, binarybaron) and
# replace the hash with the new `nix hash file <AppImage>`.
{ appimageTools, fetchurl }:
let
  pname = "eigenwallet";
  version = "5.0.5";
  src = fetchurl {
    url = "https://github.com/eigenwallet/core/releases/download/${version}/eigenwallet_${version}_amd64.AppImage";
    hash = "sha256-VICU/NZCFLkjAktBvZiWrD0nYxDnOvlGd0LsaBp6y2E=";
  };
  contents = appimageTools.extractType2 { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;
  extraInstallCommands = ''
    install -Dm444 ${contents}/*.desktop -t $out/share/applications
    substituteInPlace $out/share/applications/*.desktop \
      --replace-fail "Exec=unstoppableswap-gui-rs" "Exec=eigenwallet"
    cp -r ${contents}/usr/share/icons $out/share/ 2>/dev/null || true
  '';
}
