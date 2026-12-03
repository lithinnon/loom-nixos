{
  lib,
  buildPythonPackage,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  stdenv,
  zlib,
  huggingface-hub,
  bubblewrap,
  withHf ? true,
}:

buildPythonPackage rec {
  pname = "hrx-loom";
  version = "0.3.0";
  format = "wheel";

  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/9b/c1/86a4c6bb87d11966dc53990c1063c4dde1e7f3c5cf3efb9e03d5c75c3cc5/hrx_loom-0.3.0-py3-none-manylinux_2_39_x86_64.whl";
    hash = "sha256-YlK7DfJiNRF1vbLEqsoi/6Y9gNeRZZqk0vpckqCvQm8=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    zlib
  ];

  propagatedBuildInputs = lib.optionals withHf [
    huggingface-hub
  ];

  # Preserve $ORIGIN RPATHs for bundled companion libs (libloomc, libiree, etc.)
  # and ensure bubblewrap is available for loom-serve-sandbox.
  postFixup = ''
    if [ -f "$out/bin/loom-serve-sandbox" ]; then
      wrapProgram "$out/bin/loom-serve-sandbox" \
        --prefix PATH : "${lib.makeBinPath [ bubblewrap ]}"
    fi
  '';

  pythonImportsCheck = [ "loom" ];

  meta = {
    description = "AMD Loom compiler, runtime, and model serving tools (pre-built SDK wheel)";
    homepage = "https://rocm.github.io/hrx-system/loom/";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "loom-serve";
  };
}
