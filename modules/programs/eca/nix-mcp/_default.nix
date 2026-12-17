{ lib, python3Packages, nix, cacert, makeWrapper }:
let
  python = python3Packages.python.withPackages (ps: [ ps.mcp ]);
  # The server lives in ./server.py (D-110); the source is a directory
  # holding only that file so test edits never rebuild the package.
  serverSource = lib.fileset.toSource {
    root = ./.;
    fileset = ./server.py;
  };
in
python3Packages.buildPythonApplication {
  pname = "nix-mcp";
  version = "0.1.0";
  pyproject = false;
  src = serverSource;
  propagatedBuildInputs = [ python3Packages.mcp ];
  dontUnpack = false;
  installPhase = ''
    install -Dm755 server.py $out/libexec/nix-mcp/server.py
    substituteInPlace $out/libexec/nix-mcp/server.py \
      --replace-fail '"__PACKAGED_NIX__"' '"${nix}/bin/nix"' \
      --replace-fail '"__CACERT__"' '"${cacert}/etc/ssl/certs/ca-bundle.crt"'
    makeWrapper ${python.interpreter} $out/bin/nix-mcp \
      --add-flags "$out/libexec/nix-mcp/server.py"
  '';
  nativeBuildInputs = [ makeWrapper ];
  passthru.python = python3Packages.python;
  meta.mainProgram = "nix-mcp";
}
