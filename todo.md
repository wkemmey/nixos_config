# TODO

- once the next version of niri releases, consider setting up press and release options for mod+v
  to enable push-to-talk

- removed pkg-config; may need to be added to devenv's

Looking at your system, here are some good candidates for matugen integration:

Already Integrated ✅
Noctalia (shell/bar)
Niri (compositor borders/focus)
Foot (terminal)
Fuzzel (launcher - via emoji picker)
VS Code
Fastfetch (system info)
Firefox (via Pywalfox)
gtk (thunar, gedit)

Worth Integrating

Helix - Your helix editor could match
Yazi - File manager colors
Btop/Bottom/Htop - System monitors
Bat - Code viewer
Starship - Prompt colors (though it already has some theming)

Lower Priority:

Lazygit - Git TUI colors





software that i currently use in windows:

calibre
calculator
anki
davinci or similar

don't forget to save my wallpaper dump from pictures






sonos




Warnings about the still-hardcoded personal values (login.nix username/keyboard, git config, niri monitor outputs).





is it possible to remove all the generated color files from my repo, so i don't get a bunch of changed files just by changing wallpaper?  be careful not to break the initial install--might need to run matugen hooks upon install to generate the missing color files.
make some sensible niri bindings based around the jkli keys, and make helix use those too




should i make poweronboot false for laptops?

Enable Hardware Acceleration in NixOS

    If you have an NVIDIA GPU:
    Enable NVIDIA's VA-API translation layer (nvidia-vaapi-driver) so browsers and media players can hardware-decode AV1/HEVC/VP9 streams:
    Nix

    { pkgs, ... }:
    {
      hardware.graphics = {
        enable = true;
        extraPackages = with pkgs; [
          nvidia-vaapi-driver
        ];
      };
      environment.sessionVariables = {
        NVD_BACKEND = "direct";
        MOZ_DISABLE_RDD_SANDBOX = "1"; # Needed for Firefox hardware decode on NVIDIA
      };
    }

    If you have an Intel or AMD GPU:
    Enable VA-API drivers (intel-media-driver for newer Intel or mesa for AMD):
    Nix

    { pkgs, ... }:
    {
      hardware.graphics = {
        enable = true;
        extraPackages = with pkgs; [
          intel-media-driver # For Intel Broadwell (Gen 8) and newer
          libvdpau-va-gl
        ];
      };
    }





In the 26.11 ntfs.nix, boot.supportedFilesystems = [ "ntfs" ] installs the new ntfsprogs-plus tools instead of ntfs3g when the kernel is 7.1 or newer. It installs ntfs3g only for older kernels or when ntfs-3g is enabled explicitly. Your mounts use fsType = "ntfs-3g" on the zen kernel. Whether this bites depends on the kernel version, which I haven't checked. If you upgrade to a 7.1+ kernel and the mounts fail, set boot.supportedFilesystems = [ "ntfs-3g" ];. I haven't checked how 26.05 handles that name, so test it in a nixos-rebuild build first.




Remove the gnupg.agent block from packages.nix:11-14. Without it, SSH_AUTH_SOCK stops pointing at gpg-agent.
After the rebuild, check echo $SSH_AUTH_SOCK. It should be ssh. The gcr socket unit sets that variable in the systemd user environment, but I haven't confirmed that a terminal launched from niri inherits it.
If it's empty, set it in your session with environment.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/gcr/ssh";, or export it in config.fish.






Yes, for most settings, but not enough to justify rewriting everything.

Where options are better

Type checking and defaults: a typo or wrong type fails at evaluation. With variables.nix, a misspelled name or a missing or fallback can silently do nothing or give an unhelpful error.
No plumbing: each module that uses a variable has to do import ../../hosts/${host}/variables.nix, which requires host to be passed in. Options are read as config.x.y.
Self-documenting: the description sits next to the setting, and other modules can read the value, as packages.nix does with config.drivers.nvidia.enable.
Overridable: a profile or host can override a module's default without editing the module.
Where variables.nix is better

All of a machine's preferences are in one flat file. That's easy to scan, and install.sh can generate it.
It's simple to understand.
A middle option
Keep variables.nix as the one place you edit per host, but stop importing it in each module. Read it once, for example in the host's default.nix, and use it to set options:

Modules then only use config.*, and you keep one editable file.

For this repo I'd keep variables.nix, and write any new settings as proper options that the host or profile sets from it. Converting the existing import ... variables.nix lines is optional cleanup, with modest benefit.



consider replacing fuzzel (emoji picker and niri cheatsheet) with rofi-wayland for nicer looks
consider removing fuzzel emoji picker. noctalia has one.  only reason to keep it is in case i ever want to move away from noctalia, or choose between two desktop environments, but that would likely have many other impacts.





dev shell--------------------------------

Of course. Here is a well-commented `flake.nix` that demonstrates the hybrid "rustup + Nix Shell" approach.

This flake sets up an environment that provides `rustup` and all the necessary system libraries (like `glib`, `openssl`, etc.) from the Nix store. Inside this environment, you can then use `rustup` and `cargo` as you normally would.

A key best practice added here is the use of a `shellHook` to make `rustup` and `cargo` store their data *inside your project directory* rather than your user's home directory. This makes each project fully self-contained.

### `flake.nix` for `rustup` + Nix Shell

```nix
{
  description = "A hybrid Rust development environment using rustup and a Nix shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        # This is the development shell you will enter with `nix develop`
        devShell = pkgs.mkShell {
          # 'buildInputs' provides the dependencies for the shell environment.
          # The Nix-provided versions of these tools and libraries will be on your PATH.
          buildInputs = [
            # 1. The core tools for the hybrid approach
            # --------------------------------------------
            pkgs.rustup       # The Rust toolchain manager itself.
            pkgs.pkg-config   # The crucial bridge for *-sys crates to find C libraries.

            # 2. Example system libraries your Rust code might depend on
            # ----------------------------------------------------------
            # Add any C/system library your project needs here. Nix will ensure
            # pkg-config knows how to find them in the Nix store.
            pkgs.glib
            pkgs.openssl
            pkgs.gtk4         # For GUI apps using gtk4-rs
            pkgs.vulkan-loader # For graphics/game development with Vulkan
          ];

          # The shellHook runs commands every time you enter `nix develop`.
          shellHook = ''
            # Greet the user
            echo "--- Rustup Hybrid Nix Shell ---"

            # BEST PRACTICE: Set RUSTUP_HOME and CARGO_HOME to a project-local directory.
            # This avoids polluting your user's home directory (~/.rustup, ~/.cargo)
            # and keeps each project's toolchains and dependencies completely isolated.
            export RUSTUP_HOME="$(pwd)/.nix-rustup"
            export CARGO_HOME="$(pwd)/.nix-cargo"

            # Add the project-local cargo binaries (from `cargo install`) to the PATH.
            export PATH="$CARGO_HOME/bin:$PATH"

            # Check if a rust toolchain is installed in the local RUSTUP_HOME
            # and provide guidance to the user on the first run.
            if ! rustup toolchain list | grep -q "stable"; then
              echo ""
              echo "Rust toolchain not found in this project's environment."
              echo "To get started, please run:"
              echo "  > rustup toolchain install stable"
              echo "  > rustup default stable"
              echo ""
            fi
          '';
        };
      }
    );
}
```

### How to Use This Flake

1.  **Save the Code**: Place the code above into a file named `flake.nix` in the root of your Rust project.
2.  **Enter the Environment**: Run the following command in your terminal from the project directory:
    ```bash
    nix develop
    ```
3.  **First-Time Setup**: The `shellHook` will detect that you haven't installed a toolchain yet and will prompt you. Follow its instructions:
    ```bash
    rustup toolchain install stable
    rustup default stable
    ```
4.  **Ready to Code**: That's it! You are now in a shell where:
    *   `cargo`, `rustc`, and `rustup` commands work.
    *   Any `*-sys` crate in your project (like `glib-sys` or `openssl-sys`) will automatically find the corresponding libraries provided by Nix because `pkg-config` is correctly configured by the environment.
    *   Your Rust toolchain and compiled dependencies are neatly contained within `.nix-rustup/` and `.nix-cargo/` in your project folder. You can safely add these directories to your `.gitignore` file.


    --------------------


    Excellent question. Integrating `rust-analyzer` is the final piece of the puzzle for a smooth IDE experience.

The core challenge is that your IDE (like VS Code) runs as a separate process and doesn't automatically know about the environment you've configured in your `flake.nix`. When `rust-analyzer` starts, it won't see the special `PATH`, `RUSTUP_HOME`, or `PKG_CONFIG_PATH` variables from your `devShell`.

The solution is to use a specific IDE extension that makes your editor "Nix-aware." For VS Code, the standard tool for this is the **`nix-environment-selector`** extension.

Here is the step-by-step guide and the updated `flake.nix`.

### Step 1: Update Your `flake.nix`

We need to add `rust-analyzer` itself to the shell environment, along with the Rust standard library's source code, which `rust-analyzer` needs for "go to definition" and type analysis.

```nix
{
  description = "A hybrid Rust development environment with rust-analyzer integration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShell = pkgs.mkShell {
          buildInputs = [
            # 1. Core Tools
            pkgs.rustup
            pkgs.pkg-config

            # 2. Rust Analyzer Support
            # --------------------------
            # Add rust-analyzer to the environment. The VS Code extension will find it here.
            pkgs.rust-analyzer
            # Add the Rust standard library source code.
            pkgs.rust-src

            # 3. Example System Libraries
            pkgs.glib
            pkgs.openssl
          ];

          # Set the RUST_SRC_PATH environment variable. rust-analyzer will
          # automatically pick this up to find the standard library source.
          RUST_SRC_PATH = pkgs.rust-src.src;

          shellHook = ''
            echo "--- Rustup Hybrid Nix Shell (with rust-analyzer) ---"

            export RUSTUP_HOME="$(pwd)/.nix-rustup"
            export CARGO_HOME="$(pwd)/.nix-cargo"
            export PATH="$CARGO_HOME/bin:$PATH"

            if ! rustup toolchain list | grep -q "stable"; then
              echo ""
              echo "Rust toolchain not found. To get started, run:"
              echo "  > rustup toolchain install stable"
              echo "  > rustup default stable"
              echo ""
              echo "NOTE: rust-analyzer needs the 'rust-src' component."
              echo "You can add it by running:"
              echo "  > rustup component add rust-src"
              echo ""
            fi
          '';
        };
      }
    );
}
```

**What changed?**

1.  We added `pkgs.rust-analyzer` to `buildInputs`. This makes the `rust-analyzer` language server binary available inside the Nix environment.
2.  We added `pkgs.rust-src` to `buildInputs`.
3.  We set the `RUST_SRC_PATH` environment variable to point directly to the location of the source code provided by `pkgs.rust-src`. This is the most robust way to ensure `rust-analyzer` finds it.

### Step 2: Configure Your IDE (VS Code Example)

1.  **Install Extensions**: Make sure you have these three extensions installed in VS Code:
    *   `rust-lang.rust-analyzer` (the official one)
    *   `jnoortheen.nix-ide` (A good alternative is `arrterian.nix-env-selector` )
    *   `bbenoist.Nix` (for syntax highlighting)

2.  **Configure `rust-analyzer`**: Open your VS Code settings (`settings.json`) and add the following line. This tells the extension *not* to download its own binary, but to use the one provided by our Nix environment.

    ```json
    {
        "rust-analyzer.server.path": "rust-analyzer"
    }
    ```
    This simply tells it to find `rust-analyzer` on the `PATH`. The `nix-ide` extension will handle making sure the correct `PATH` is used.

### Step 3: The Workflow in Action

1.  **Close and Re-open VS Code**: Open your Rust project folder in VS Code.

2.  **Allow the Nix Environment**: The `nix-ide` extension will detect your `flake.nix` and show a prompt at the bottom-right corner asking for permission to load it. It will look something like this:

    > `Nix-IDE: Select nix-shell environment for this workspace...`

    Click it and select `flake.nix` (`devShell`).

3.  **It Just Works**: The extension will now automatically load the Nix environment *for the VS Code window*. When the `rust-analyzer` extension tries to start its server, it will do so within this Nix-prepared environment.

### How It All Works Together

1.  `nix-ide` runs `nix develop` in the background and applies the resulting environment (all the `PATH`s and other variables) to your VS Code session.
2.  The `rust-analyzer` extension starts and looks for a binary named `rust-analyzer` on the `PATH` (per our `settings.json`). It finds the one from our `flake.nix`.
3.  The `rust-analyzer` server process inherits the full Nix environment.
4.  When it needs to check your code:
    *   It finds the `rust-src` because `RUST_SRC_PATH` is set.
    *   When it needs to build a proc-macro that depends on `glib`, it runs `cargo check`, which correctly finds `glib` because `PKG_CONFIG_PATH` is set.

You now have a perfectly integrated setup where your interactive terminal (`nix develop`) and your IDE's language server share the exact same reproducible environment.

---------------------------

Of course. Setting up `direnv` with Neovim is a fantastic workflow. It's arguably the most seamless way to work with Nix-defined environments in a terminal-based editor.

The magic of this setup is that the act of simply `cd`-ing into your project directory is enough to load the entire environment. Neovim, when opened, will inherit this environment automatically, making your Language Server Protocol (LSP) client work perfectly.

Here is the complete, step-by-step guide.

---

### The Goal

1.  When you `cd` into your project folder, `direnv` will automatically run `nix develop` in the background.
2.  When you open Neovim, it will inherit the environment from `direnv`.
3.  Your LSP client (`nvim-lspconfig`) will start `rust-analyzer` within this correct environment, giving it access to `rustup`, `pkg-config`, `glib`, etc.

---

### Step 1: Install and Configure `direnv` on NixOS

First, you need to ensure `direnv` is installed and properly "hooked" into your shell.

In your `/etc/nixos/configuration.nix`, enable the `direnv` program. This is the most idiomatic way as it also handles the shell hooks for you.

```nix
# /etc/nixos/configuration.nix
{ pkgs, ... }: {
  # ... other config
  programs.direnv = {
    enable = true;
    # This automatically handles hooking direnv into bash, zsh, and fish.
    # It's equivalent to manually adding `eval "$(direnv hook ...)"`
    nix-direnv.enable = true;
  };
}
```

After adding this, rebuild your system:
```bash
sudo nixos-rebuild switch
```
And restart your shell session (close and reopen your terminal) for the changes to take effect. The `nix-direnv.enable` option automatically adds support for the `use flake` command we'll need next.

---

### Step 2: Create the Project `.envrc` File

Now, tell `direnv` what to do when you enter your project directory.

In the root of your project (the same directory where your `flake.nix` lives), create a new file named `.envrc`.

```bash
# In your project's root, create this file:
# file: .envrc

use flake
```

That's it. This one command instructs `direnv` to load the `devShell` from the `flake.nix` in the current directory.

The first time you `cd` into this directory, `direnv` will show a security warning and refuse to run. You must explicitly grant it permission by running:

```bash
direnv allow
```

From now on, `direnv` will automatically load/unload the environment every time you enter/leave this directory. You'll see a message like `direnv: loading ~/path/to/project/.envrc`.

---

### Step 3: Configure Neovim

You need to ensure Neovim has two things:
1.  An LSP client configured for Rust (`nvim-lspconfig` + `rust-analyzer`).
2.  A plugin to make Neovim aware of `direnv`.

Here is an example using the popular `lazy.nvim` package manager. You can adapt this to any other plugin manager.

```lua
-- Example using lazy.nvim
-- file: ~/.config/nvim/lua/plugins/lsp.lua (or similar)

return {
  -- 1. The core LSP configuration engine
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      -- Ensure rust-analyzer is installed via Mason or your preferred method
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
    },
    config = function()
      local lspconfig = require("lspconfig")
      local capabilities = require("cmp_nvim_lsp").default_capabilities()

      -- This sets up rust-analyzer to be started by nvim-lspconfig.
      -- It will automatically run inside the direnv-provided environment.
      lspconfig.rust_analyzer.setup({
        capabilities = capabilities,
        -- You can add server-specific settings here if needed
        -- settings = { ... }
      })
    end,
  },

  -- 2. The direnv integration plugin
  {
    "nvim-treesitter/nvim-treesitter", -- direnv plugin has a treesitter dependency
    opts = {
      ensure_installed = "bash" -- required by nvim-direnv
    }
  },
  {
    "leoluz/nvim-dap-go", -- direnv plugin has a dap-go dependency
    module = "dap-go"
  },
  {
    "mfussenegger/nvim-dap", -- direnv plugin has a dap dependency
    module = "dap"
  },
  {
    "rcarriga/nvim-dap-ui", -- direnv plugin has a dap-ui dependency
    module = "dapui"
  },
  {
    "theHamsta/nvim-dap-virtual-text", -- direnv plugin has a dap-virtual-text dependency
    module = "dap-virtual-text"
  },
  {
    'https://git.sr.ht/~motorto/nvim-direnv',
    config = function()
      require('direnv').setup()
    end,
  }
}
```

**Why this works:** The `nvim-direnv` plugin ensures that your project's `.envrc` is loaded *before* `nvim-lspconfig` tries to start the `rust-analyzer` server. This means the server process spawns with the full environment, and the circle is complete.

---

### The Final Workflow

Once the setup above is complete, here is what your day-to-day workflow looks like:

1.  **Open a terminal.**
2.  **Navigate to your project:**
    ```bash
    cd ~/my-rust-project
    # direnv automatically loads the Nix environment
    # Output: direnv: loading ~/my-rust-project/.envrc
    ```
3.  **Launch Neovim:**
    ```bash
    nvim .
    ```
4.  **Start coding.** Your `rust-analyzer` LSP will start up, correctly find `rust-src`, and be able to compile `sys` crates because it can see `pkg-config` and all the libraries from your `flake.nix`.

It feels completely seamless, as if the tools were globally installed, but you get all the power and reproducibility of a per-project Nix environment.

---------------














Here are the three cleanest ways to avoid capturing OBS on your setup:
1. Block OBS from Screencasts Natively in Niri (block-out-from = "screencast")

Niri has a built-in window rule that tells its PipeWire screencast portal to completely hide specific windows from screen recordings—even if OBS is open on the exact same workspace you are recording.

Add this to your Niri config (~/.config/niri/config.kdl):
Code snippet

window-rule {
    match app-id=r#"^com\.obsproject\.Studio$"#
    block-out-from "screencast"
}

    What happens: Whenever you share your screen or workspace via xdg-desktop-portal-gnome / PipeWire, Niri masks out the OBS window from the video stream. You can start, pause, and stop recordings right in front of yourself without OBS ever appearing in the saved video file.

    Verification: Start a test recording with OBS visible on screen; play back the resulting file and confirm the OBS window is absent from the captured frame.

2. Trigger OBS via Niri Keybinds + obs-cmd (Zero Window Switching)

If you keep OBS tucked away on a dedicated workspace (say, workspace 9 or a scratch workspace) and never want to switch to it during a session, control it via OBS's built-in WebSocket server using obs-cmd (pkgs.obs-cmd):

    Enable WebSockets in OBS:
    Open OBS → Tools → WebSocket Server Settings → check Enable WebSocket server (default port 4455; disable authentication for local-only use or set a password).

    Bind start/stop shortcuts in Niri (config.kdl):
    Code snippet

    binds {
        Mod+Shift+R { spawn "obs-cmd" "recording" "toggle"; }
        Mod+Shift+P { spawn "obs-cmd" "recording" "pause"; }
    }

    What happens: You open OBS once on a background workspace, authorize the PipeWire screen/workspace share, switch to your target workspace, and then press Mod+Shift+R whenever you are ready to start and stop—producing a clean recording from frame one with zero trimming needed.

    Verification: Press your bound hotkey while on another workspace and check the Noctalia system tray icon for OBS (or run obs-cmd recording status in foot) to confirm recording toggles cleanly without switching workspaces.

3. Capture a Specific Window Instead of the Entire Monitor

In OBS's Screen Capture (PipeWire) source properties (when the xdg-desktop-portal picker pops up), Niri lets you choose between sharing an entire Monitor or a single Window (such as foot or a browser).

    If you pick a specific window in the portal dialog, OBS only records that window—switching workspaces or bringing OBS to the foreground will never enter the recording at all. (Note: Niri's portal supports single-window and whole-output capture, rather than capturing an arbitrary workspace container by itself).

Summary of Recommended Setup

Combining #1 (block-out-from = "screencast") and #2 (obs-cmd keybinds in Niri) gives you the best of both worlds: you can start/stop recordings blindly from any workspace with a hotkey, and even if you do bring OBS onto your active monitor to check audio levels, Niri keeps it invisible in the recorded output.















if i don't install it in home manager, how do i get the plugins?
+1 thought
Good question — the short answer is: the NixOS system-level programs.obs-studio module has the exact same plugins option as the home-manager one. Both just wrap your plugin packages into OBS via pkgs.wrapOBS under the hood.
So the plugin line is identical either way — you're only choosing where the block lives:
plugins = with pkgs.obs-studio-plugins; [
  wlrobs
  obs-pipewire-audio-capture
  obs-source-clone
  obs-move-transition
  obs-composite-blur
  obs-backgroundremoval
];
The two options, concretely
Option A — keep OBS in home-manager, add virtual camera to boot.nix (recommended)
Leave modules/home/obs-studio.nix exactly as it is now (plugins work as-is). Just add the missing system bits to modules/core/boot.nix:
boot.extraModprobeConfig = ''
  options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
'';
# plus security.polkit.enable = true (in security.nix)
This keeps OBS a user package and avoids any duplication.
Option B — move OBS entirely to the system level
Delete modules/home/obs-studio.nix, and put this in a NixOS module (e.g. modules/core/packages.nix or a small modules/core/obs-studio.nix):
programs.obs-studio = {
  enable = true;
  enableVirtualCamera = true;
  plugins = with pkgs.obs-studio-plugins; [
    wlrobs
    obs-pipewire-audio-capture
    obs-source-clone
    obs-move-transition
    obs-composite-blur
    obs-backgroundremoval
  ];
};
Here enableVirtualCamera does exist (it's the NixOS option), and it wires up v4l2loopback + polkit for you.
My recommendation
Option A. The only thing Option B buys you is that enableVirtualCamera handles the modprobe + polkit lines automatically — but it drags OBS into environment.systemPackages (system-wide) as a side effect, which is redundant with your current home-manager install and against your "dotfiles/home-manager manages user apps" preference. Since boot.nix already loads v4l2loopback, Option A is a two-line addition.
Want me to do Option A — add the extraModprobeConfig to boot.nix and security.polkit.enable = true to security.nix?
Build · DeepSeek V4 Pro · 22.4s · 104.4 tok/s · 1.6s ttft
you misunderstand--my preference is dotfiles and no home manager unless absolutely necessary.  there are a few things it's necessary for, like installing vscode extensions, so i thought it was necessary for obs plugins too.  but for now no changes; i'll consider changing it later
+1 thought
Understood — thanks for clarifying. And you're right to reconsider: OBS plugins are not one of the "home-manager is necessary" cases.
VS Code extensions genuinely require home-manager (there's no NixOS system-level way to declare them — that's a real necessity). But OBS plugins are available at the NixOS system level too, via programs.obs-studio.plugins (same wrapOBS mechanism). So OBS is a candidate to move entirely out of home-manager and into a system module — which would actually align better with your dotfiles-first preference, not worse.
To summarize the lay of the land for whenever you revisit it:
- Keep in home-manager: VS Code extensions (and the other genuinely user-scoped things you already have there).
- Can move to system level cleanly: OBS (plugins + optional enableVirtualCamera in one place, no home-manager involved).
- Dotfiles: everything app-config stays as-is.
No changes made. When you're ready, the move is just: delete modules/home/obs-studio.nix, add a programs.obs-studio = { enable = true; plugins = [ ... ]; }; block in a NixOS module, and drop obs-studio from the modules/home/default.nix imports. Just say the word and I'll do it.


investigate why ntfs configuration was added to hardware.nix, which isn't supposed to be edited.  where should it go?  upgrade to ntfs3


kdenlive

herdr

