{
  description = "Pure Lua Jira client with a bring-your-own HTTP engine";

  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixpkgs-unstable";
  };

  outputs =
    {
      flake-utils,
      nixpkgs,
      ...
    }:
    flake-utils.lib.eachSystem
      [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ]
      (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          source = pkgs.lib.cleanSource ./.;
          luaVersions = {
            lua52 = pkgs.lua5_2;
            lua53 = pkgs.lua5_3;
            lua54 = pkgs.lua5_4;
            lua55 = pkgs.lua5_5;
          };

          mkLuaPackage =
            lua:
            lua.pkgs.buildLuarocksPackage {
              pname = "luajira";
              version = "0.1.0-1";
              src = source;
              rockspecFilename = "luajira-0.1.0-1.rockspec";
              propagatedBuildInputs = [ ];
              doCheck = true;
              checkPhase = ''
                runHook preCheck
                ${lua}/bin/lua spec/run.lua
                runHook postCheck
              '';
              meta = {
                description = "Pure Lua Jira client with a bring-your-own HTTP engine";
                homepage = "https://github.com/guilh/luajira";
                license = pkgs.lib.licenses.mit;
              };
            };

          mkSourceCheck =
            name: nativeBuildInputs: command:
            pkgs.runCommand name
              {
                inherit nativeBuildInputs;
                src = source;
              }
              ''
                cp -R "$src" source
                chmod -R u+w source
                cd source
                ${command}
                touch "$out"
              '';

          mkTest =
            name: lua:
            mkSourceCheck "luajira-test-${name}" [ lua ] ''
              ${lua}/bin/lua spec/run.lua
            '';

          mkSyntax =
            name: lua:
            mkSourceCheck "luajira-syntax-${name}" [ lua ] ''
              find lua spec -type f -name '*.lua' -exec ${lua}/bin/luac -p {} +
            '';

          formatterScript = pkgs.writeShellApplication {
            name = "luajira-format";
            runtimeInputs = [
              pkgs.nixfmt
              pkgs.stylua
            ];
            text = ''
              if [ "''${1:-}" = "--check" ]; then
                stylua --check lua spec
                nixfmt --check flake.nix
              else
                stylua lua spec
                nixfmt flake.nix
              fi
            '';
          };

          testScripts = builtins.mapAttrs (
            name: lua:
            pkgs.writeShellApplication {
              name = "luajira-test-${name}";
              runtimeInputs = [ lua ];
              text = "exec lua spec/run.lua";
            }
          ) luaVersions;

          lintScript = pkgs.writeShellApplication {
            name = "luajira-lint";
            runtimeInputs = [ pkgs.lua52Packages.luacheck ];
            text = "exec luacheck lua spec";
          };

          staticScript = pkgs.writeShellApplication {
            name = "luajira-static";
            runtimeInputs = [ pkgs.emmylua-check ];
            text = "exec emmylua_check --warnings-as-errors lua";
          };

          coverageLua = pkgs.lua5_2.withPackages (luaPackages: [ luaPackages.luacov ]);
          coverageScript = pkgs.writeShellApplication {
            name = "luajira-coverage";
            runtimeInputs = [ coverageLua ];
            text = ''
              rm -f luacov.stats.out luacov.report.out
              lua -lluacov spec/run.lua
              luacov
              cat luacov.report.out
            '';
          };

          rockspecScript = pkgs.writeShellApplication {
            name = "luajira-rockspec";
            runtimeInputs = [ pkgs.lua52Packages.luarocks ];
            text = "exec luarocks lint luajira-0.1.0-1.rockspec";
          };

          nixLintScript = pkgs.writeShellApplication {
            name = "luajira-nix-lint";
            runtimeInputs = [
              pkgs.deadnix
              pkgs.statix
            ];
            text = ''
              deadnix --fail flake.nix
              statix check flake.nix
            '';
          };

          mkApp = program: {
            type = "app";
            inherit program;
            meta.description = "luajira development command";
          };

          mkDevShell =
            lua:
            pkgs.mkShellNoCC {
              packages = [
                (lua.withPackages (
                  luaPackages: with luaPackages; [
                    luacheck
                    luacov
                    luarocks
                  ]
                ))
                pkgs.deadnix
                pkgs.emmylua-check
                pkgs.emmylua-doc-cli
                pkgs.lua-language-server
                pkgs.nixfmt
                pkgs.selene
                pkgs.statix
                pkgs.stylua
              ];
            };
        in
        {
          packages = (builtins.mapAttrs (_: mkLuaPackage) luaVersions) // {
            default = mkLuaPackage luaVersions.lua52;
          };

          checks = {
            format = mkSourceCheck "luajira-format-check" [
              pkgs.nixfmt
              pkgs.stylua
            ] "${formatterScript}/bin/luajira-format --check";
            lint = mkSourceCheck "luajira-lint-check" [ pkgs.lua52Packages.luacheck ] ''
              luacheck lua spec
            '';
            static = mkSourceCheck "luajira-static-check" [ pkgs.emmylua-check ] ''
              emmylua_check --warnings-as-errors lua
            '';
            rockspec = mkSourceCheck "luajira-rockspec-check" [ pkgs.lua52Packages.luarocks ] ''
              luarocks lint luajira-0.1.0-1.rockspec
            '';
            nix =
              mkSourceCheck "luajira-nix-check"
                [
                  pkgs.deadnix
                  pkgs.statix
                ]
                ''
                  deadnix --fail flake.nix
                  statix check flake.nix
                '';
            test-lua52 = mkTest "lua52" luaVersions.lua52;
            test-lua53 = mkTest "lua53" luaVersions.lua53;
            test-lua54 = mkTest "lua54" luaVersions.lua54;
            test-lua55 = mkTest "lua55" luaVersions.lua55;
            syntax-lua52 = mkSyntax "lua52" luaVersions.lua52;
            syntax-lua53 = mkSyntax "lua53" luaVersions.lua53;
            syntax-lua54 = mkSyntax "lua54" luaVersions.lua54;
            syntax-lua55 = mkSyntax "lua55" luaVersions.lua55;
            package-lua52 = mkLuaPackage luaVersions.lua52;
            package-lua53 = mkLuaPackage luaVersions.lua53;
            package-lua54 = mkLuaPackage luaVersions.lua54;
            package-lua55 = mkLuaPackage luaVersions.lua55;
          };

          apps = {
            test = mkApp "${testScripts.lua52}/bin/luajira-test-lua52";
            test52 = mkApp "${testScripts.lua52}/bin/luajira-test-lua52";
            test53 = mkApp "${testScripts.lua53}/bin/luajira-test-lua53";
            test54 = mkApp "${testScripts.lua54}/bin/luajira-test-lua54";
            test55 = mkApp "${testScripts.lua55}/bin/luajira-test-lua55";
            format = mkApp "${formatterScript}/bin/luajira-format";
            lint = mkApp "${lintScript}/bin/luajira-lint";
            static = mkApp "${staticScript}/bin/luajira-static";
            coverage = mkApp "${coverageScript}/bin/luajira-coverage";
            rockspec = mkApp "${rockspecScript}/bin/luajira-rockspec";
            nix-lint = mkApp "${nixLintScript}/bin/luajira-nix-lint";
          };

          devShells = (builtins.mapAttrs (_: mkDevShell) luaVersions) // {
            default = mkDevShell luaVersions.lua52;
          };

          formatter = formatterScript;
        }
      );
}
