{ pkgs, ... }: {
  nixpkgs.config.allowUnfree = true;

  programs.vscode = {
    enable = true;
    # wrap vscode so its native extensions (copilot's rust tls layer) can
    # dlopen openssl's libs (libssl.so.3 / libcrypto.so.3); nix keeps them in
    # the store, not /usr/lib, and nix-ld only reaches unpatched binaries
    package = pkgs.symlinkJoin {
      name = "vscode-with-openssl";
      paths = [ pkgs.vscode ];
      meta = pkgs.vscode.meta // { mainProgram = "code"; };
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        rm -f "$out/bin/code"
        makeWrapper "${pkgs.vscode}/bin/code" "$out/bin/code" \
          --suffix LD_LIBRARY_PATH : "${pkgs.openssl.out}/lib"
      '';
    };

    # extensions managed by nix (declarative, reproducible)
    # settings managed via dotfiles (easier to edit frequently)
    profiles.default.extensions = with pkgs.vscode-extensions; [
      github.copilot
      github.copilot-chat
      jeff-hykin.better-nix-syntax
      rust-lang.rust-analyzer
      vadimcn.vscode-lldb
      tamasfe.even-better-toml
      usernamehw.errorlens
      mkhl.direnv
    ];
  };
}
