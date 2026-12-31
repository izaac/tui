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

# Run the hello example in a real terminal.
hello:
    alr -C examples/hello run

# Remove build artifacts everywhere.
clean:
    alr clean
    alr -C examples/hello clean
    alr -C tests clean
    alr -C tests/interactive clean
