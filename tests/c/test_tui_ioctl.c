/* Bounded regression harness for src/posix/tui_ioctl.c. */
#define _DEFAULT_SOURCE 1
#include "tui_ioctl.h"

#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <unistd.h>

int main(void) {
   int fds[2];
   int pending = -1;
   struct winsize ws;
   char data[3] = {'a', 'b', 'c'};

   assert(pipe(fds) == 0);
   assert(tui_ioctl3(fds[0], FIONREAD, &pending) == 0);
   assert(pending == 0);
   assert(write(fds[1], data, sizeof data) == (ssize_t)sizeof data);
   pending = -1;
   assert(tui_ioctl3(fds[0], FIONREAD, &pending) == 0);
   assert(pending == (int)sizeof data);
   errno = 0;
   assert(tui_ioctl3(-1, FIONREAD, &pending) == -1);
   assert(errno == EBADF);
   memset(&ws, 0, sizeof ws);
   errno = 0;
   assert(tui_ioctl3(fds[0], TIOCGWINSZ, &ws) == -1);
   assert(errno == ENOTTY);
   close(fds[0]);
   close(fds[1]);
   puts("test_tui_ioctl: ok");
   return 0;
}
