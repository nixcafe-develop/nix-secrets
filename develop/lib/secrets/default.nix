# Maps the files declared in `settings.secrets` to their recipient keys.
{ lib, ... }:
let
  keys = import ../keys/default.nix { inherit lib; };
  config = (import ../settings/default.nix { inherit lib; }).secrets;

  mkPath = lib.concatStringsSep "/";

  # Name/value pairs for each file of each program under `prefix`.
  mkEntries =
    prefix: publicKeys: programs:
    lib.concatLists (
      lib.mapAttrsToList (
        program: files:
        map (file: {
          name = mkPath (
            prefix
            ++ [
              program
              file
            ]
          );
          value = { inherit publicKeys; };
        }) files
      ) programs
    );

  # Files under `<prefix>/users/<user>` are encrypted to that user's keys.
  mkUserEntries =
    prefix: users:
    lib.concatLists (
      lib.mapAttrsToList (
        user:
        mkEntries (
          prefix
          ++ [
            "users"
            user
          ]
        ) keys.users.${user}.publicKeys
      ) users
    );

  # Global host files go to the machine's host keys, its users and the recovery
  # keys.
  mkHostSecrets =
    hostname: hostCfg:
    mkEntries [
      "hosts"
      hostname
      "global"
    ] keys.computed.${hostname}.keys (hostCfg.global or { })
    ++ mkUserEntries [
      "hosts"
      hostname
    ] (hostCfg.users or { });

  # Global shared files go to every machine key set and the recovery keys.
  mkSharedSecrets =
    sharedCfg:
    mkEntries [
      "shared"
      "global"
    ] keys.computed.allKeys (sharedCfg.global or { })
    ++ mkUserEntries [ "shared" ] (sharedCfg.users or { });

  # Repository path of a shared user secret. Throws if it is not declared.
  mkSharedSecretDest =
    user: program: file:
    let
      files =
        config.shared.users.${user}.${program}
          or (throw "user ${user} program ${program} not declared in shared secrets config");
    in
    if lib.elem file files then
      mkPath [
        "shared"
        "users"
        user
        program
        file
      ]
    else
      throw "file ${file} not in shared secrets config for user ${user} program ${program}";

  # Recipient keys of a shared secret, looked up by repository path.
  mkSharedSecretRecipients =
    path: (lib.listToAttrs (mkSharedSecrets config.shared)).${path}.publicKeys;
in
{
  inherit
    mkPath
    config
    mkSharedSecretDest
    mkSharedSecretRecipients
    mkHostSecrets
    mkSharedSecrets
    ;
}
