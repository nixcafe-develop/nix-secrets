# Derivations built from the values in `lib/settings`.
{ lib, ... }:
let
  settings = import ../settings/default.nix { inherit lib; };
  secrets = import ../secrets/default.nix { inherit lib; };

  # `settings.generatedAgeFiles` with the repository path of each target added.
  # Throws if a target is missing from `settings.secrets`.
  generatedAgeFiles = map (
    entry:
    entry
    // {
      dest = secrets.mkSharedSecretDest entry.user entry.program entry.file;
    }
  ) settings.generatedAgeFiles;

  # `out` holds the plaintext, `encrypted` the armored age file.
  mkAgeEncrypted =
    {
      pkgs,
      name,
      text,
      recipients,
    }:
    pkgs.runCommand name
      {
        outputs = [
          "out"
          "encrypted"
        ];
        nativeBuildInputs = [ pkgs.age ];
        source = pkgs.writeText "plaintext" text;
        recipientsFile = pkgs.writeText "age-recipients" (lib.concatStringsSep "\n" recipients + "\n");
      }
      ''
        cat "$source" > "$out"
        age -a -R "$recipientsFile" -o "$encrypted" "$source"
      '';

  # `mkAgeEncrypted` with the recipients of the file that `package` generates.
  mkGeneratedAgeEncrypted =
    {
      pkgs,
      name,
      text,
      package,
    }:
    let
      entry = lib.findFirst (e: e.package == package) null generatedAgeFiles;
    in
    if entry == null then
      throw "package ${package} not in generatedAgeFiles"
    else
      mkAgeEncrypted {
        inherit pkgs name text;
        recipients = secrets.mkSharedSecretRecipients entry.dest;
      };

  # `settings.buildMachines` with `publicKey` turned into `publicHostKey`.
  # Nix expects the base64 of the whole "ssh-ed25519 AAAA..." line. There is no
  # builtin base64 encoder, so a derivation computes it and is read back during
  # evaluation.
  mkBuildMachines =
    pkgs:
    map (
      machine:
      removeAttrs machine [ "publicKey" ]
      // lib.optionalAttrs (machine.publicKey != null) {
        publicHostKey = builtins.readFile (
          pkgs.runCommand "base64-host-key-${machine.hostName}" { } ''
            printf '%s' ${lib.escapeShellArg machine.publicKey} | base64 -w0 > "$out"
          ''
        );
      }
    ) settings.buildMachines;
in
{
  inherit
    generatedAgeFiles
    mkAgeEncrypted
    mkGeneratedAgeEncrypted
    mkBuildMachines
    ;
}
