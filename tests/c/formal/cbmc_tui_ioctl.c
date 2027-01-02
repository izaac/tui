/* CBMC harness for src/posix/tui_ioctl.c. Invoke with:
   cbmc cbmc_tui_ioctl.c --function harness_ioctl --bounds-check
        --pointer-check --signed-overflow-check
*/
#include <errno.h>
#include <sys/ioctl.h>

static int model_rc;

static int model_ioctl(int fd, unsigned long request, ...) {
   (void)fd;
   (void)request;
   return model_rc;
}

#define ioctl model_ioctl
#include "../../../src/posix/tui_ioctl.c"
#undef ioctl

void harness_ioctl(void) {
   int fd;
   unsigned long request;
   void *arg;
   int rc;

   model_rc = rc;
   __CPROVER_assert(tui_ioctl3(fd, request, arg) == rc,
                    "tui_ioctl3 forwards the ioctl return value");
}
