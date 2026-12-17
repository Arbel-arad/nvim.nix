{ nvimSize, inputs, pkgs, pkgs-stable, lib }: let

  enableExtra = nvimSize <= 600;

  inherit (pkgs.stdenv.hostPlatform) system;

  nib = inputs.nib.packages.${system}.default;

in {
  extraPackages = lib.optionals enableExtra [
    pkgs-stable.sbomnix
    nib
  ];

  languages = {
    nix = {
      enable = true;

      lsp = {
        enable = true;
        servers = [
          "nil"
          "nixd"
        ];
      };

      extraDiagnostics = {
        enable = true;
        types = [
          "statix"
          "deadnix"
        ];
      };
    };
  };

  lsp = {
    servers = {
      nib = {
        enable = true;

        cmd = [
          "${nib}/bin/nib"
          "lsp"
        ];

        filetypes = [
          "nix"
        ];

        root_markers = [
          "nib.toml"
          "flake.nix"
          ".git"
        ];
      };

      nil = {
        enable = lib.mkForce false;

        cmd = lib.mkForce [
          "${lib.getExe pkgs.nil}"
        ];

        filetypes = [
          "nix"
        ];

        root_markers = [
          "flake.nix"
          ".git"
        ];

        on_attach = lib.generators.mkLuaInline /* Lua */ ''
          function(client, bufnr)
            client.server_capabilities.hoverProvider = false
            client.server_capabilities.completionProvider = false
            -- Fixes comment highlighting (https://github.com/OXY2DEV/markview.nvim)
            --client.server_capabilities.documentHighlightProvider = false
            vim.api.nvim_set_hl(0, "@lsp.type.comment.nix", {})
          end
        '';

        settings.nil = {
          diagnostics = {
            ignored = [
              #"unused_binding"
              "unused_with"
            ];
          };

          nix = {
            binary = if enableExtra then
              lib.getExe pkgs.lixPackageSets.latest.lix
            else
              "nix"
            ;

            maxMemoryMB = 16384;

            flake = {
              autoArchive = true;

              #autoEvalInputs = true;

              nixpkgsInputName = "nixpkgs";
            };
          };
        };

        capabilities = {

        };
      };

      nixd = lib.mkIf enableExtra {
        enable = lib.mkForce false;

        cmd = lib.mkForce [
          "${lib.getExe pkgs.nixd}"
          "--log=error"
        ];

        filetypes = [
          "nix"
        ];

        root_markers = [
          "flake.nix"
          "flake.lock"
          ".git"
        ];

        on_attach = lib.generators.mkLuaInline /* Lua */ ''
          function(client, bufnr)
            --client.server_capabilities.hoverProvider = false
            --client.server_capabilities.completionProvider = false
          end
        '';

        settings.nixd = {
          nixpkgs = {
            expr = "import <nixpkgs> { }";
          };

          formatting = {
            command = [
              (lib.getExe pkgs.nixfmt)
            ];
          };

          diagnostic = {
            suppress = [
              "sema-unused-def-let"
            ];
          };

          options = let

            lsp-input = inputs.lsp-inputs + /.;

          in {
            nixos = {
              expr = "(builtins.getFlake \"${lsp-input}\").nixosConfigurations.default.options";
            };
            home-manager = {
              expr = "(builtins.getFlake \"${lsp-input}\").homeConfigurations.default.options";
            };
            home-manager-module = {
              expr = "(builtins.getFlake \"${lsp-input}\").nixosConfigurations.home-manager.options.home-manager.users.type.getSubOptions []";
            };
            flake-parts = {
              expr = "(builtins.getFlake \"${lsp-input}\").debug.options";
            };
            flake-parts-per-system = {
              expr = "(builtins.getFlake \"${lsp-input}\").currentSystem.options";
            };
          };
        };

        /*capabilities = {
          textDocument = {
            hover = false;
            signatureHelp = false;
            documentSymbol = false;

            foldingRange = {
              dynamicRegistration = false;
              lineFoldingOnly = true;
            };
          };
        };*/
      };
    };
  };
}
