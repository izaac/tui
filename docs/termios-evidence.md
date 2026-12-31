# termios layout verification evidence (2026-12-30)

Probe: tsize.c (offsetof/sizeof/constants), compiled with nixpkgs gcc 16.2.

## Linux (plex, NixOS, glibc 2.44, x86_64, via tailscale ssh)

sizeof_termios=60 off_iflag=0 off_oflag=4 off_cflag=8 off_lflag=12 off_line=16 off_cc=17
off_ispeed=52 off_ospeed=56 NCCS=32 TIOCGWINSZ=5413 ECHO=10(oct)=8 ICANON=2 ISIG=1
IEXTEN=100000(oct)=0x8000 BRKINT=2 ICRNL=400(oct)=0x100 INPCK=20(oct)=0x10 ISTRIP=40(oct)=0x20
IXON=2000(oct)=0x400 OPOST=1 CS8=60(oct)=0x30 VMIN=6 VTIME=5 sizeof_winsize=8

## macOS (Mac, Apple Silicon, SDK headers)

sizeof_termios=72 off_iflag=0 off_oflag=8 off_cflag=16 off_lflag=24 off_line=none off_cc=32
off_ispeed=56 off_ospeed=64 NCCS=20 TIOCGWINSZ=40087468 ECHO=10(oct)=8 ICANON=400(oct)=0x100
ISIG=200(oct)=0x80 IEXTEN=2000(oct)=0x400 BRKINT=2 ICRNL=400(oct)=0x100 INPCK=20(oct)=0x10
ISTRIP=40(oct)=0x20 IXON=1000(oct)=0x200 OPOST=1 CS8=1400(oct)=0x300 VMIN=16 VTIME=17
sizeof_winsize=8

Both match the per-OS Ada records (Convention => C) in src/posix/{linux,macos}. Linux kernel struct
(NCCS=19) differs; glibc converts in tcgetattr/tcsetattr, so the user-space layout above is
authoritative.
