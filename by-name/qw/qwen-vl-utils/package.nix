{
  lib,
  fetchPypi,
  python3Packages,
}:

python3Packages.buildPythonPackage rec {
  pname = "qwen-vl-utils";
  version = "0.0.14";
  pyproject = true;

  src = fetchPypi {
    pname = "qwen_vl_utils";
    inherit version;
    hash = "sha256-nHytWugDs6EPi7cZTesSrqzdAy+S9CJOiAxzWHpzRq0=";
  };

  build-system = [ python3Packages.hatchling ];

  dependencies = with python3Packages; [
    av
    packaging
    pillow
    requests
    # imported at module level but not declared in pyproject.toml
    numpy
    torch
    torchvision
  ];

  optional-dependencies = {
    decord = [ python3Packages.decord ];
  };

  pythonImportsCheck = [ "qwen_vl_utils" ];

  meta = {
    description = "Helpers to process vision inputs (images, videos) for Qwen-VL models";
    homepage = "https://github.com/QwenLM/Qwen2-VL/tree/main/qwen-vl-utils";
    license = lib.licenses.asl20;
  };
}
