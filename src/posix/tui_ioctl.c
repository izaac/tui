/* Ada imports cannot express variadic C. On arm64 the variadic ioctl
   reads its third argument from the stack, so bind this fixed-arg
   wrapper instead. */
#include "tui_ioctl.h"

#include <sys/ioctl.h>

int tui_ioctl3 (int fd, unsigned long request, void *arg) {
  return ioctl (fd, request, arg);
}
