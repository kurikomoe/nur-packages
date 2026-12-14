{
  lib,
  stdenv,
  sources,
  pkgs,
  buildGoModule,
  fetchFromGitHub,
  makeWrapper,
  zenity,
  tmux,
  openssh,
  # 上游 go.mod 里 `go` 指令要求的版本，手动跟随上游升级
  minimalGoVersion ? "1.26",
  ...
}: let
  system = stdenv.hostPlatform.system;

  # nixpkgs 的版本化 builder 命名规则：1.26 -> buildGo126Module
  minimalGoModuleName = "buildGo${lib.replaceStrings ["."] [""] minimalGoVersion}Module";

  # 在 pkgs.buildGoModule 和 minimalGoVersion 之间取较新者。
  # 默认 Go 够新时只走 buildGoModule，完全不去碰版本化 builder ——
  # 将来 nixpkgs 把旧的 buildGo126Module 删了也不影响这里。
  # 只有默认 Go 太旧（比如 nixos-25.11 的 1.25）才回退到版本化 builder。
  goModule =
    if lib.versionAtLeast pkgs.go.version minimalGoVersion
    then buildGoModule
    else pkgs.${minimalGoModuleName}
      or (throw "trzsz-ssh.nix: 当前 nixpkgs 的 Go 是 ${pkgs.go.version}，低于所需的 ${minimalGoVersion}，且没有 ${minimalGoModuleName}");

  trzsz-ssh = goModule rec {
    inherit (sources.trzsz-ssh) pname version src;

    nativeBuildInputs = [makeWrapper];
    buildInputs = [trzsz zenity tmux openssh];

    buildPhase = ''
      go build -o bin/tssh ./cmd/tssh
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      install -Dm755 bin/tssh -t $out/bin/
      runHook postInstall
    '';

    fixupPhase = ''
      wrapProgram "$out/bin/tssh" \
        --set PATH ${lib.makeBinPath buildInputs}
    '';

    vendorHash = "sha256-6Lklyt3A9KEMgxcCgpZEplO0XxrtEFvCzye71EfIeGc=";
    # latest vesion: https://github.com/trzsz/trzsz-ssh
  };

  trzsz = goModule rec {
    inherit (sources.trzsz) pname version src;

    nativeBuildInputs = [makeWrapper];
    buildInputs = [zenity tmux];

    buildPhase = ''
      go build -o bin/trzsz ./cmd/trzsz
      go build -o bin/tsz ./cmd/tsz
      go build -o bin/trz ./cmd/trz
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      install -Dm755 bin/* -t $out/bin/
      runHook postInstall
    '';

    fixupPhase = ''
      for exe in trz tsz trzsz; do
        wrapProgram "$out/bin/$exe" \
          --set PATH ${lib.makeBinPath buildInputs}
      done
    '';

    vendorHash = "sha256-dPJq/mygUX67APLQeEsuh6LIqzwfabsSwqthEkFM3ag=";
    # latest vesion: https://github.com/trzsz/trzsz-go
  };
in {
  recurseForDerivations = true;
  inherit trzsz trzsz-ssh;
}
