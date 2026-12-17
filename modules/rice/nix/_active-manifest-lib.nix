# The shared active-theme library lives in ./_active-manifest-lib.sh
# (D-110). The theme adapters prepend that file to their scripts.
# rice-query and rice-terminal are still inline writeShellScriptBin
# scripts, so they get it as a string here, with realpath pinned as
# before. Delete this shim when they move to files.
{ pkgs }:
builtins.replaceStrings
  [ "$(realpath " ]
  [ "$(${pkgs.coreutils}/bin/realpath " ]
  (builtins.readFile ./_active-manifest-lib.sh)
