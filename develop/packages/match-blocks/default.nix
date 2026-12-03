{ lib, pkgs, ... }:
let
  inherit (lib) keys;
  cfg = lib.settings.ssh;

  machineHosts = lib.genAttrs cfg.fromMachines (name: keys.hosts.${keys.machines.${name}.host});
  allHosts = machineHosts // cfg.matchBlocksExtra;

  # Hosts without `endpoint.hostName` get no block.
  mkBlock =
    name: host:
    let
      endpoint = host.endpoint or { };
    in
    lib.optional ((endpoint.hostName or null) != null) (
      lib.concatStringsSep "\n" (
        [
          "Host ${name}"
          "  HostName ${endpoint.hostName}"
        ]
        ++ lib.optional ((endpoint.user or null) != null) "  User ${endpoint.user}"
        ++ lib.optional ((endpoint.port or null) != null) "  Port ${toString endpoint.port}"
        ++ [ "  IdentityFile ${endpoint.identityFile or "~/.ssh/id_ed25519"}" ]
      )
    );

  blocks = lib.concatLists (lib.mapAttrsToList mkBlock allHosts);
in
lib.builders.mkGeneratedAgeEncrypted {
  inherit pkgs;
  name = "block_config";
  package = "match-blocks";
  text = lib.concatStringsSep "\n\n" blocks + "\n";
}
