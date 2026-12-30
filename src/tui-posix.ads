--  Posix: OS-neutral parent for the thin POSIX bindings. The only
--  OS-specific child is Tui.Posix.Termios, whose spec and body live in
--  src/posix/<os>/ and are selected by the GPR from the Alire host OS.

package Tui.Posix is
end Tui.Posix;
