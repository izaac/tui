# Ada development environment

How the tui and tui-ping projects are developed on NixOS (primary) and macOS. The same tools work on
any Linux with Alire, GNAT and GPRbuild installed.

## Toolchain (already on our machines)

nixos-config home/dev.nix installs on workstations (Linux and macOS):

- `alire` (alr 2.1), a wrapped `gprbuild`, and `gnat` 16.2 (Ada 2022)
- `just` for task recipes (each repo has a `justfile`: build, validate, test, run, clean, packages)
- `ada-language-server` from izaac/nix-packages (prebuilt GPL-3.0 binary, Linux and macOS);
  `alr toolchain` shows the nix toolchain as external
- `gdb` on Linux; macOS uses `lldb` (gdb needs codesigning there)

Alire is the Cargo of Ada: `alr build`, `alr test`, `alr with`. GPRbuild is the Make of Ada: the
`.gpr` files define projects, sources and switches, and Alire generates the small
`config/*_config.gpr` projects for each crate.

First checkout of tui-ping needs the library next to it because the pin is relative (`../tui`):

    git clone https://github.com/izaac/tui
    git clone https://github.com/izaac/tui-ping

## Daily commands

Inside either repo:

    just build       # alr build
    just validate    # -gnatwe, -gnato, -gnatVa, -gnata, -gnaty style checks (warnings are errors)
    just test        # AUnit plus pty integration (and orphan regression)
    just clean

tui only: `just hello` runs the example. tui-ping: `just run example.com`, `just nix-build`,
`just packages 0.1.0 amd64`.

Without just: `alr build`, `alr test`, `alr run -- <target>`, `alr -C examples/hello run`.

The validation profile is the formatting and hardening gate: it adds `-gnato` (overflow checks),
`-gnatVa` (all validity checks), `-gnata` (assertions and contracts) and `-fstack-protector-strong`
for C sources, on top of `-gnatwa -gnatwe -gnaty`. GNAT style checks flag tabs, length, casing and
spacing. nixpkgs GNAT does not ship gnatpp, so the style check is the formatter contract. Release
builds keep `-gnatwa` without `-gnatwe`.

## Editors

Helix: Ada is built in (tree-sitter grammar, `ada-language-server`). With `ada_language_server` on
PATH, open any `.ads` or `.adb` file in the repo and the language server starts; `alire.toml` /
`*.gpr` mark the project root.

Neovim (LazyVim): nixos-config adds `nvim/lua/plugins/ada.lua`, enabling the `ada_ls` server from
nvim-lspconfig and the `ada` treesitter parser. Mason is disabled; the server comes from the user
profile PATH installed by nixos-config. Go to definition, hover and diagnostics work once the
project builds (`alr build` generates the config projects ALS reads).

## Debugging

- Linux: `gdb bin/tui_ping` (Ada-aware; set breakpoints on Ada subprograms).
- macOS: `lldb bin/tui_ping` (the Nix toolchain uses DWARF symbols).
- For release investigations use the validation build first; the pty harness in tests/interactive is
  the quickest way to reproduce terminal behavior.

## Tests and CI

- Pure logic: headless AUnit in tests/.
- Runtime checks: the test GPRs (`tests/tui_tests.gpr` and `tests/interactive/tui_interactive.gpr`)
  compile test code with `-gnata`, `-gnato` and `-gnatVa`, so contracts, assertions, overflow checks
  and validity checks execute during the suite. The tests link `../tui.gpr`, whose objects would
  otherwise follow Alire's configured build profile (release for `alr test`); `tests/run_all.sh`
  exports `TUI_PROFILE=validation` and `tui.gpr` honors that external to build the library from
  `obj/validation` with the validation switches (`-gnata`, `-gnato`, `-gnatVa`, `-gnatwe` and
  `-gnaty` checks). `just test` runs `alr test` and `alr test` runs `tests/run_all.sh`, so both
  local and CI Test runs execute library and test contract checks. Set `TUI_PROFILE=validation` when
  invoking `gprbuild` directly if you need the same library checks outside the script; verbose
  builds print the chosen object directory.
- Terminal lifecycle: tests/interactive pty bridge plus driver, asserting header, braille output,
  exit status, alt-screen/cursor restore, and orphan teardown with red-green evidence in
  docs/redgreen/.
- Builds are reproducible with `nix build .` (tui-ping flake) and `alr build` (with the sibling tui
  checkout).

## Proofs

SPARK proofs cover the pure cores listed in `prove.gpr`: `Tui.Geometry` and `Tui.Style`. Both units
use `pragma SPARK_Mode (On)`; Geometry carries arithmetic preconditions for overflow freedom
(`Right`, `Bottom`, `Area`, `Contains`, `Inner`, `Outer`), and Style proves `Patch` plus the
modifier `"or"` postcondition with a loop invariant in the body. The current run reports 61 checks,
all proved by CVC5 (0 unproved), with no `pragma Assume`. `Tui.Layout` follows in E2. `Tui.Buffer`
and `Tui.Canvas` are planned/evaluated later: their proofs are blocked on heap access and
`Unbounded_String`.

Run from the repository root on Linux x86_64 (the nixpkgs gnatprove toolchain is not available for
aarch64-darwin; use a Linux CI runner or plex over ssh):

    just prove

or directly:

    nix shell nixpkgs#gnat15Packages.gnatprove nixpkgs#gnat15Packages.gnat \
      nixpkgs#gnat15Packages.gprbuild nixpkgs#z3 nixpkgs#cvc5 \
      -c gnatprove -P prove.gpr --level=2

`prove.gpr` lists only the proven sources (`tui.ads`, `tui-geometry.ads`, `tui-style.ads`,
`tui-style.adb`), uses `obj/prove`, and needs no Alire `config/` project. `gnatprove` is pinned to
the `gnat15Packages` set because the default nixpkgs gnat16 set has `gnatprove = null`; z3 and cvc5
supply the provers (alt-ergo is unfree in nixpkgs and omitted).

## Benchmarks

`just bench` builds the library and the nested `benchmarks/` crate in release mode, then runs
`benchmarks/run.py`. The Ada harness in `benchmarks/src/tui_bench.adb` warms up each case and
reports the best of three runs for buffer diff, string and span writes, canvas line and glyph paths,
ANSI SGR formatting, and the `Tui.Testing` render, text and SVG pipelines. `run.py` appends the
child process peak RSS and wall time rows to the report: `ru_maxrss` is normalized to bytes (macOS
reports bytes, Linux reports KiB) and printed as MB (MiB), so the RSS row is comparable across CI
runners. It also supports `--out FILE`.

The `Benchmarks` GitHub workflow runs on `v*` tags and manual dispatch. It writes the report to the
job summary, uploads it as the `bench-report` artifact, and attaches it to the matching GitHub
release for tags. Treat wall time numbers as budgets and deltas on the same runner rather than
absolute guarantees: shared CI runners are noisy, so compare same-runner runs. For RSS on tui-ping
live runs, use `pty_capture --stats`.

## Snapshots

`Tui.Testing` renders a `Draw` callback into an in-memory `Tui.Buffer` with no terminal, raw mode,
ANSI escapes, or POSIX calls. `To_Text` produces a deterministic UTF-8 line grid and `To_SVG` a
standalone dark-theme SVG, so the plain text and SVG goldens are readable by agents and diff
cleanly. `Check_Snapshot` compares actual output with the golden file byte for byte and prints a
line diff on mismatch. Regenerate the goldens with:

    UPDATE_SNAPSHOTS=1 alr test

tui-ping keeps its goldens under `tests/snapshots/tui-ping/` (for example `ping_fixture.txt` and
`ping_fixture.svg`) and renders the same `Ping_Render` package that the live app uses.

## Troubleshooting ALS diagnostics

If an editor shows "cannot find name" for everything (even Ada, GNAT, Tui), ALS failed to load the
project, usually because its embedded GPR2 cannot see the nixpkgs GNAT toolchain. nixos-config fixes
this by generating a toolchain configuration project with gprconfig and writing
`~/.config/als/config.json` with `gprConfigurationFile` pointing at it.

Check:

- `cat ~/.config/als/config.json` exists and its file path is readable.
- `alr build` has run once in the repo (generates `config/*_config.gpr`).
- Restart the editor or LSP after rebuilding the profile.

ALS logs land in `~/.als/ada_ls_log.*.log`; "libraries are not supported on this platform" or
stalled project loading point at this toolchain config.

## Linux notes

The toolchain lives in the home profile (home/dev.nix) on NixOS desktops; servers like plex do not
get it by design. On non-Nix Linux use your distro packages or Alire's toolchain
(`alr toolchain --select gnat_native gprbuild`), which needs no nix gprconfig wrapper. On a fresh
non-Nix machine ALS can be taken from the AdaCore release tarballs; our nix-packages derivation
shows the layout.
