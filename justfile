# Ada development tasks for the tui library (Alire + GPRbuild).

# List recipes.
default:
    @just --list

# Build the library.
build:
    alr build

# Build the validation profile (GNAT style checks, warnings clean).
validate:
    alr build --validation

# Headless AUnit tests plus the pty integration harness.
test:
    alr test

# Run the fuzz seed smoke through every harness (AFL++ QEMU runs on Linux).
fuzz:
    sh tests/fuzz/run_fuzz.sh --smoke

# Generate the API reference with GNATdoc into docs/api.
docs:
    sh tools/gen_docs.sh

# Prove the Geometry, Style, Layout, Unicode and drawing arithmetic SPARK cores (needs x86_64-linux or plex).
prove:
    sh tools/nix_pinned.sh gnat15Packages.gnatprove gnat15Packages.gnat gnat15Packages.gprbuild z3 cvc5 -- gnatprove -P prove.gpr --level=2 -j8 --timeout=5

# Run the hello example in a real terminal.
hello:
    alr -C examples/hello run

# Build the benchmarks in release mode and print the report.
bench:
    alr -n build
    alr -n -C benchmarks build --release
    python3 benchmarks/run.py benchmarks/bin/tui_bench

# Run the C shim security audit gate (analyzers, sanitizers, Valgrind, formal).
c-audit:
    #!/bin/sh
    set -eu
    if [ "$(uname -s)" = Darwin ]; then
        pkgs="clang-tools cppcheck flawfinder cbmc gcc python3"
    else
        pkgs="clang clang-tools cppcheck flawfinder cbmc gcc valgrind frama-c python3"
    fi
    exec sh tools/nix_pinned.sh $pkgs -- sh tools/c_audit.sh

# Run strict Python gates: ruff, ruff format, mypy, bandit, tests and Hypothesis properties.
py-check:
    sh tools/py_check.sh check

# Format Python sources with ruff.
py-fmt:
    sh tools/py_check.sh fmt

# Run Python unit checks and Hypothesis property tests.
py-test:
    sh tools/py_check.sh test

# Lint and format-check Markdown (shared pinned script).
lint-md:
    sh tools/md_check.sh check

# Auto-fix Markdown formatting and lint issues.
fmt-md:
    sh tools/md_check.sh format

# Remove build artifacts everywhere.
clean:
    alr clean
    alr -C examples/hello clean
    alr -C tests clean
    alr -C tests/interactive clean
    alr -C benchmarks clean
    rm -rf tests/fuzz/obj tests/fuzz/bin
