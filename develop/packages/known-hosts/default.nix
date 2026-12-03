{ lib, pkgs, ... }:
let
  inherit (lib) keys;
  cfg = lib.settings.ssh;

  machineHosts = lib.genAttrs cfg.fromMachines (name: keys.hosts.${keys.machines.${name}.host});
  allHosts = machineHosts // cfg.knownHostsExtra;

  toLines =
    entry:
    let
      names =
        if cfg.format == "compact" then [ (lib.concatStringsSep "," entry.hostNames) ] else entry.hostNames;
    in
    lib.concatMap (name: map (key: "${name} ${key}") entry.publicKeys) names;

  lines = lib.concatMap toLines (lib.attrValues allHosts);
in
lib.builders.mkGeneratedAgeEncrypted {
  inherit pkgs;
  name = "known_hosts";
  package = "known-hosts";
  text = lib.concatStringsSep "\n" lines + "\n";
}
