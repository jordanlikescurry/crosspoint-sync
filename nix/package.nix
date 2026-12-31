{ pkgs, lib }:

with pkgs;
let
  pluginSrc = fetchFromGitHub {
    owner = "itsthisjustin";
    repo = "tauri-plugin-system-components";
    rev = "1dec0c9b16b5168f6e9705e23ee92e8d305307c6";
    hash = "sha256-cEMOAAMcs+6fS5/0Vp0EaurudRd8xjBJkLWh83ew9Ys=";
  };

  pnpm = pnpm_10; 

  tauri = stdenv.mkDerivation {
    pname = "tauri-plugin-system-components";
    version = "git";
    src = pluginSrc;

    pnpmDeps = fetchPnpmDeps {
      pname = "tauri-plugin-system-components";
      version = "git";
      inherit (tauri) src;
      inherit pnpm;
      fetcherVersion = 4; 
      #hash = lib.fakeHash;
      hash = "sha256-X9HWRnlg3Dj9HfWHB0OEMQ+rmdHX1zzJG/HUYoLRFCg=";
    };

    nativeBuildInputs = [
      pnpm
      nodejs
      pnpmConfigHook
    ];

    buildPhase = ''
      runHook preBuild
      pnpm run build
      runHook postBuild
    '';
    installPhase = ''
      mkdir -p "$out"
      cp -r . "$out/"
    '';
  };
  web = buildNpmPackage {
    pname = "crosspoint-sync-web";
    version = "git";
    src = ../app;

    npmDeps = importNpmLock {
      npmRoot = ../app;
      fetcherOpts = {
        # Keep the Git source override that matches the lockfile entry.
        # ...
      };
    };

    npmConfigHook = importNpmLock.npmConfigHook;

    npmFlags = [ "--ignore-scripts" ];

    buildPhase = ''
    runHook preBuild

    rm -rf node_modules/@sosweetham/tauri-plugin-system-components-api
    mkdir -p node_modules/@sosweetham
    cp -r ${tauri} node_modules/@sosweetham/tauri-plugin-system-components-api
    chmod -R u+w node_modules/@sosweetham/tauri-plugin-system-components-api

    npx vite build

    runHook postBuild
  '';

    installPhase = ''
    mkdir -p "$out"
    cp -r ./dist "$out/"
  '';
  };
in 
buildNpmPackage {
  pname = "crosspoint-sync";
  version = "git";
  src = ../.;

  npmDeps = importNpmLock {
    npmRoot = ../.;
  };

  npmConfigHook = importNpmLock.npmConfigHook;

  buildPhase = ''
      npm run build
    '';

  installPhase = ''
      runHook preInstall
      mkdir -p $out/lib $out/bin
      mkdir -p $out/app
      cp -r ${web}/dist $out/app
      cp -r package.json dist node_modules assets migrations $out/lib/
      makeWrapper ${lib.getExe nodejs} $out/bin/crosspoint-sync \
        --add-flags "$out/lib/dist/index.js" \
        --set WEB_APP_DIR "$out/app/dist"
      runHook postInstall
    '';
  nativeBuildInputs = [ makeWrapper ];

  meta = {
    description = "Reading progress sync, stats and highlights for any KOSync-compatible e-reader";
    homepage = "https://github.com/crosspoint-reader/crosspoint-sync";
    mainProgram = "crosspoint-sync";
  };
}
