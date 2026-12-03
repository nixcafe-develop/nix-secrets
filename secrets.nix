# Rules file for ragenix and agenix. Declare files in
# `develop/lib/settings/default.nix`, not here.
let
  # nixpkgs comes from the flake inputs, so NIX_PATH is not needed.
  inherit ((builtins.getFlake (toString ./.)).inputs.nixpkgs) lib;

  inherit (import ./develop/lib/secrets/default.nix { inherit lib; })
    config
    mkHostSecrets
    mkSharedSecrets
    ;
in
lib.listToAttrs (
  lib.concatLists (lib.mapAttrsToList mkHostSecrets config.hosts) ++ mkSharedSecrets config.shared
)
