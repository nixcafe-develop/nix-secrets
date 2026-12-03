{
  inputs,
  pkgs,
  system,
  ...
}:
let
  inherit (inputs.self.checks.${system}) git-hooks;
in
pkgs.mkShell {
  packages = with pkgs; [
    ragenix
    age-plugin-yubikey
    vim
    neovim
    nano
  ];

  shellHook = ''
    ${git-hooks.shellHook}

    if command -v code > /dev/null 2>&1 && [[ -z ''${SSH_CONNECTION:-} ]]; then
      export EDITOR='code --wait'
    fi
  '';
  buildInputs = git-hooks.enabledPackages;
}
