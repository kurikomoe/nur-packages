{
  lib,
  sources,
  kutils,
  stdenvNoCC,
  autoPatchelfHook,
  ...
}: let
  pname = "antigravity";

  ress = rec {
    x86_64-linux = sources.antigravity;
  };

  res = kutils.getResBySystem pname ress;

  platforms = builtins.attrNames ress;
  mainProgram = "antigravity";
in
  stdenvNoCC.mkDerivation rec {
    inherit pname;
    inherit (res) version src;

    sourceRoot = ".";

    nativeBuildInputs = [autoPatchelfHook];

    dontStrip = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 ${mainProgram} $out/bin/${mainProgram}
      ln -s ${mainProgram} $out/bin/agy
      runHook postInstall
    '';

    doInstallCheck = true;

    installCheckPhase = ''
      runHook preInstallCheck
      export HOME="$TMPDIR"
      $out/bin/${mainProgram} --version
      $out/bin/agy --version
      runHook postInstallCheck
    '';

    meta = with lib; {
      description = "Terminal interface for Google's Antigravity AI agent platform";
      homepage = "https://github.com/google-antigravity/antigravity-cli";
      downloadPage = "https://github.com/google-antigravity/antigravity-cli/releases";
      sourceProvenance = with sourceTypes; [binaryNativeCode];
      license = licenses.unfree;
      inherit mainProgram platforms;
    };
  }
