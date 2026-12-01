/* SPDX-License-Identifier: Apache-2.0 */
/* Let the stock daemon use only Grover's volatile shadow partition set. */
#define _GNU_SOURCE
#include <dirent.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <string.h>

#define STOCK "/dev/block/bootdevice/by-name"
#define SHADOW "/mnt/grover-rmt"

struct path_pair { const char *stock; const char *shadow; };
#define PART(n) { STOCK "/" n, SHADOW "/" n }
static const struct path_pair paths[] = {
    { STOCK, SHADOW }, PART("modemst1"), PART("modemst2"), PART("fsc"), PART("fsg"),
};

static const char *rmt_path(const char *path)
{
    unsigned i;
    for (i = 0; i < sizeof(paths) / sizeof(paths[0]); i++) {
        if (!strcmp(path, paths[i].stock)) return paths[i].shadow;
    }
    return path;
}

int open(const char *path, int flags, ...)
{
    int (*real_open)(const char *, int, ...) = dlsym(RTLD_NEXT, "open");
    if (!real_open) { errno = ENOSYS; return -1; }
    if (flags & O_CREAT) {
        va_list args;
        va_start(args, flags);
        int mode = va_arg(args, int);
        va_end(args);
        return real_open(rmt_path(path), flags, mode);
    }
    return real_open(rmt_path(path), flags);
}

DIR *opendir(const char *path)
{
    DIR *(*real_opendir)(const char *) = dlsym(RTLD_NEXT, "opendir");
    if (!real_opendir) { errno = ENOSYS; return NULL; }
    return real_opendir(rmt_path(path));
}
