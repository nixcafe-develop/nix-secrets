# Everything you configure besides the keys in `lib/keys`.
#
# Replace the placeholder hostnames, IPs and public keys below with your own
# values before encrypting secrets.
{ lib, ... }:
let
  keys = import ../keys/default.nix { inherit lib; };
in
{
  # Every `.age` file in the repository. `secrets.nix` reads this list.
  #
  #   hosts.<machine>.global.<program>       hosts/<machine>/global/<program>/
  #   hosts.<machine>.users.<user>.<program> hosts/<machine>/users/<user>/<program>/
  #   shared.global.<program>                shared/global/<program>/
  #   shared.users.<user>.<program>          shared/users/<user>/<program>/
  secrets = {
    hosts = {
      hostname = {
        global = {
          wireguard = [ "example.conf.age" ];
        };

        users = {
          alice = {
            wireguard = [ "example.conf.age" ];
          };
        };
      };

      hostname2 = {
        global = {
          wireguard = [ "example.conf.age" ];
        };

        users = {
          alice = {
            wireguard = [ "example.conf.age" ];
          };
        };
      };
    };

    shared = {
      global = {
        wireguard = [ "example.conf.age" ];
      };

      users = {
        alice = {
          wireguard = [ "example.conf.age" ];
          ssh = [
            "known_hosts.age"
            "block_config.age"
          ];
        };
      };
    };
  };

  # Input of the `known-hosts` and `match-blocks` packages.
  ssh = {
    # Machine names from `lib/keys`.
    fromMachines = [
      "hostname"
      "hostname2"
    ];

    # "compact" joins the host names of a key on one known_hosts line.
    # "expanded" writes one line per host name.
    format = "compact";

    # known_hosts entries for hosts that are not in `lib/keys`.
    knownHostsExtra = {
      example-host = {
        hostNames = [
          "example-host.example.com"
        ];
        publicKeys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI<example-host-key>"
        ];
      };
    };

    # SSH config blocks for hosts that are not in `lib/keys`.
    matchBlocksExtra = {
      example-host = {
        endpoint = {
          hostName = "198.51.100.10";
          port = 22;
          user = "root";
        };
      };
    };
  };

  # Packages whose output is installed as a shared user secret by
  # `update-secrets`. The target file must also be listed in `secrets`.
  generatedAgeFiles = [
    {
      package = "known-hosts";
      output = "encrypted";
      user = "alice";
      program = "ssh";
      file = "known_hosts.age";
    }
    {
      package = "match-blocks";
      output = "encrypted";
      user = "alice";
      program = "ssh";
      file = "block_config.age";
    }
  ];

  # `nix.buildMachines` entries with a raw `publicKey` line (or null). Read them
  # through `lib.builders.mkBuildMachines pkgs`.
  buildMachines = [ ];

  # `networking.hosts` shape, built from each machine's `endpoint.hostName`.
  hosts =
    lib.foldl'
      (acc: m: if m.ip == null then acc else acc // { ${m.ip} = (acc.${m.ip} or [ ]) ++ [ m.name ]; })
      { }
      (
        map (name: {
          inherit name;
          ip = (keys.hosts.${keys.machines.${name}.host}.endpoint or { }).hostName or null;
        }) (lib.attrNames keys.machines)
      );
}
