{
  inputs,
  lib,
  pkgs,
  system,
  ...
}:
let
  packages = inputs.self.packages.${system};

  script = pkgs.writeShellApplication {
    name = "update-secrets";
    runtimeInputs = [
      pkgs.git
      pkgs.coreutils
    ];
    text = ''
      root="$(git rev-parse --show-toplevel)"

      ${lib.concatMapStringsSep "\n" (file: ''
        mkdir -p "$(dirname "$root/${file.dest}")"
        install -m 0644 "${packages.${file.package}.${file.output}}" "$root/${file.dest}"
      '') lib.builders.generatedAgeFiles}
    '';
  };
in
{
  type = "app";
  program = "${script}/bin/update-secrets";
  meta.description = "Copy the generated .age files into the repository";
}
