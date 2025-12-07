{
  description = "Advent of Code 2025 - Zig (FlameFlag)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
        "aarch64-linux"
      ];

      perSystem =
        {
          config,
          self',
          inputs',
          pkgs,
          system,
          ...
        }:
        let
          days = pkgs.lib.range 1 12;
          dayCommands = pkgs.lib.concatMapStringsSep "\n" (
            day: "zig build day${toString day} - Build day${toString day}"
          ) days;
          runAllScriptFile = pkgs.writeText "run-all.sh" (builtins.readFile ./run_all.sh);
        in
        {
          devShells.default = pkgs.mkShell {
            buildInputs = builtins.attrValues { inherit (pkgs) zig zls; };
            shellHook = ''
              echo "Zig AOC"
              echo "Zig version: $(zig version)"
              echo ""
              echo "Available commands:"
              ${dayCommands}
              echo "  zig build                   - Build all days"
              echo "  zig run verify_answers.zig  - Verify answers"
            '';
          };

          packages.default = pkgs.stdenv.mkDerivation {
            pname = "aoc";
            version = "1.0.0";
            src = ./.;

            buildInputs = builtins.attrValues { inherit (pkgs) zig; };

            buildPhase = ''
              export ZIG_GLOBAL_CACHE_DIR="$TMPDIR/zig-global-cache"
              export ZIG_LOCAL_CACHE_DIR="$TMPDIR/zig-local-cache"
              mkdir -p "$ZIG_GLOBAL_CACHE_DIR" "$ZIG_LOCAL_CACHE_DIR"
              zig build
            '';

            installPhase = ''
              mkdir -p "$out/bin"
              cp -r zig-out/bin/* "$out/bin/" 2>/dev/null || true

              for d in day{1..12}; do
                if [ -x "$out/bin/$d" ]; then
                  mkdir -p "$out/share/days/$d"
                  mv "$out/bin/$d" "$out/share/days/$d/$d"
                  if [ -f "$src/$d/puzzle.txt" ]; then
                    cp "$src/$d/puzzle.txt" "$out/share/days/$d/"
                  fi

                  {
                    echo '#!/usr/bin/env sh'
                    echo 'set -e'
                    echo 'SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"'
                    echo 'cd "$SCRIPT_DIR/../share/days/'"$d"'"'
                    echo 'exec "./'"$d"'" "$@"'
                  } > "$out/bin/$d"
                  chmod +x "$out/bin/$d"
                fi
              done

              cp ${runAllScriptFile} "$out/bin/aoc"
              chmod +x "$out/bin/aoc"
            '';

            dontUseZigCheck = true;
          };
        };
    };
}
