/* SPDX-License-Identifier: Apache-2.0 */
/* The init SELinux transition strips linker environment variables. Set them
 * only after entering the confined daemon domain, then exec without a
 * further domain transition. Never grant init -> daemon noatsecure. */
#define LOG_TAG "GroverRmtExec"
#include <log/log.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(void)
{
    static const char binary[] = "/vendor/bin/grover_rmt_storage";
    if (setenv("LD_LIBRARY_PATH", "/vendor/lib/grover-rmt", 1) ||
        setenv("LD_PRELOAD", "/vendor/lib/libgrover_rmt_path.so", 1)) {
        ALOGE("Unable to configure linker for the factory RMT daemon");
        return 1;
    }
    execl(binary, binary, (char *)NULL);
    ALOGE("Exec of RMT daemon failed: %s", strerror(errno));
    return 1;
}
