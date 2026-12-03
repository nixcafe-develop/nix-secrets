# Public keys, hosts and machines.
#
# Replace every placeholder key below with your own before encrypting secrets.
{ lib, ... }:
let
  keys = {
    # Added to every global secret. Keep the private key offline.
    recoveryKeys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI<recovery-key>"
    ];

    users = {
      alice = {
        publicKeys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI<alice-key-1>"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI<alice-key-2>"
        ];
      };

      bob = {
        publicKeys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI<bob-key>"
        ];
      };
    };

    hosts = {
      hostname = {
        hostNames = [
          "hostname"
          "hostname.example.com"
        ];

        publicKeys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI<hostname-host-key>"
        ];

        endpoint = {
          hostName = "hostname.example.com";
          port = 22;
          user = "root";
        };
      };

      hostname2 = {
        hostNames = [
          "hostname2"
          "hostname2.example.com"
        ];

        publicKeys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI<hostname2-host-key>"
        ];

        endpoint = {
          hostName = "192.0.2.10";
          port = 2222;
          user = "root";
        };
      };
    };

    # A machine pairs a host entry with the users allowed on it.
    machines = {
      hostname = {
        host = "hostname";
        users = [ "alice" ];
      };

      hostname2 = {
        host = "hostname2";
        users = [
          "alice"
          "bob"
        ];
      };
    };

    # Derived from the values above: one entry per machine, plus `allKeys`.
    computed =
      let
        perMachine = lib.mapAttrs (
          _: machine:
          let
            host = keys.hosts.${machine.host};
            hostKeys = host.publicKeys;
            userKeys = lib.concatMap (user: keys.users.${user}.publicKeys) machine.users;
          in
          {
            inherit hostKeys userKeys;
            keys = hostKeys ++ userKeys ++ keys.recoveryKeys;
            endpoint = host.endpoint or null;
            sharedSecretRecipient = machine.sharedSecretRecipient or true;
          }
        ) keys.machines;
      in
      perMachine
      // {
        allKeys = lib.unique (
          keys.recoveryKeys
          ++ lib.concatMap (machine: machine.keys) (
            lib.filter (machine: machine.sharedSecretRecipient) (lib.attrValues perMachine)
          )
        );
      };
  };
in
keys
