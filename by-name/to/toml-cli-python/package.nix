{
  lib,
  fetchPypi,
  python3Packages,
}:

python3Packages.buildPythonApplication rec {
  pname = "toml-cli";
  version = "0.8.2";
  pyproject = true;

  src = fetchPypi {
    pname = "toml_cli";
    inherit version;
    hash = "sha256-7GH7/l8Nby1r/Z4RJ8rTinl7hoWpNYny4i79FosMyGY=";
  };

  build-system = with python3Packages; [ hatchling ];

  dependencies = with python3Packages; [
    jmespath
    regex
    tomlkit
    typer
  ];

  pythonImportsCheck = [ "toml_cli" ];

  meta = {
    description = "Command line interface for reading and editing TOML files";
    homepage = "https://github.com/mrijken/toml-cli";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ teto ];
    mainProgram = "toml";
  };
}
