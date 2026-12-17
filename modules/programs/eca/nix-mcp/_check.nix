{ runCommand, writeText, writeTextFile, python3Packages, nix-mcp, nix, cacert }:
let
  python = python3Packages.python.withPackages (ps: [ ps.mcp ]);
  # Test sources live in ./tests (D-110).
  fakeNixText = builtins.readFile ./tests/fake_nix.py;
  fakeNixSource = writeText "fake_nix.py" fakeNixText;
  fakeNix = writeTextFile {
    name = "nix-mcp-test-nix";
    destination = "/bin/nix";
    executable = true;
    text = "#!${python.interpreter}\n${fakeNixText}";
  };
  testServerSource = ./tests/test_server.py;
  testProtocolSource = ./tests/test_protocol.py;
  testServer = nix-mcp.override { nix = fakeNix; };
  testSource = runCommand "nix-mcp-test-source" { } ''
    mkdir -p $out/tests
    cp ${nix-mcp.src}/server.py $out/server.py
    cp ${fakeNixSource} $out/tests/fake_nix.py
    cp ${testServerSource} $out/tests/test_server.py
    cp ${testProtocolSource} $out/tests/test_protocol.py
  '';
in
runCommand "nix-mcp-check"
{
  src = testSource;
  nativeBuildInputs = [ python nix-mcp testServer ];
} ''
  export PYTHONDONTWRITEBYTECODE=1
  export PYTHONPATH=$src
  export NIX_MCP_TEST_PYTHON=${python.interpreter}
  export NIX_MCP_TEST_NIX=${fakeNix}/bin/nix
  export NIX_MCP_TEST_SERVER=${testServer}/bin/nix-mcp
  export NIX_MCP_PRODUCTION_SERVER=${nix-mcp}/bin/nix-mcp
  export NIX_MCP_EXPECTED_NIX=${nix}/bin/nix
  export NIX_MCP_EXPECTED_CACERT=${cacert}/etc/ssl/certs/ca-bundle.crt
  help="$(${nix-mcp}/bin/nix-mcp --help)"
  printf '%s\n' "$help" | grep -F -- '--config CONFIG'
  if printf '%s\n' "$help" | grep -E -- '--(nix|fake|override|root)'; then
    echo 'unexpected public option' >&2
    exit 1
  fi
  ${python.interpreter} -B -c 'import importlib.metadata, mcp; assert importlib.metadata.version("mcp") == "${python3Packages.mcp.version}"'
  test_log=$(mktemp)
  if ! ${python.interpreter} -B -m unittest discover -s $src/tests -v 2>&1 | tee "$test_log"; then
    exit 1
  fi
  if grep -E '(^| )[0-9]+ skipped|skipped ' "$test_log"; then
    echo 'skipped tests are not allowed' >&2
    exit 1
  fi
  touch $out
''
