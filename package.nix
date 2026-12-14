{
  lib,
  stdenv,
  makeWrapper,
  bun,
  nodejs,
  git,
  openssh,
  python3,
  cloudflared,
  less,
  bash,
  coreutils,
  gnutar,
  bzip2,
  upstreamPkg,
  opencodeCli,
}:

let
  inherit (upstreamPkg) core;
  runtimePath = lib.makeBinPath [
    bun
    nodejs
    git
    openssh
    python3
    cloudflared
    less
    bash
    coreutils
    # tar + bzip2: the Docker recipe installs them for local dictation
    # model extraction (a .tar.bz2 unpacked via tar, #2887).
    gnutar
    bzip2
    opencodeCli
  ];
in
stdenv.mkDerivation {
  pname = "openchamber";
  version = upstreamPkg.version;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    mkdir -p "$out/bin"
    install -Dm644 ${upstreamPkg.src}/packages/web/public/pwa-512.png \
      "$out/share/icons/hicolor/512x512/apps/openchamber.png"
    makeWrapper "${bun}/bin/bun" "$out/bin/openchamber" \
      --run 'export OPENCHAMBER_DATA_DIR="''${OPENCHAMBER_DATA_DIR:-''${XDG_CONFIG_HOME:-$HOME/.config}/openchamber}"' \
      --add-flags "${core}/lib/openchamber/packages/web/build/bin/cli.js" \
      --prefix PATH : "${runtimePath}" \
      --set NODE_ENV production \
      --set LANG C.UTF-8
  '';

  passthru = { inherit (upstreamPkg) core bunDeps src; };

  meta = upstreamPkg.meta // {
    platforms = [ "x86_64-linux" ];
  };
}
