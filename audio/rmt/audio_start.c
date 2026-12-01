/* SPDX-License-Identifier: Apache-2.0 */
/* Grover boot-time NV snapshot and MDSP reference manager. */
#define _GNU_SOURCE
#define LOG_TAG "GroverAudioInit"
#include <stdbool.h>
#include <stddef.h>
#include <cutils/properties.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/magic.h>
#include <log/log.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statfs.h>
#include <time.h>
#include <unistd.h>
#include "msm_ipc.h"

#define ROOT "/mnt/grover-rmt"
#define RMT_PROP "vendor.grover.audio.snapshot"
#define DSP_PROP "vendor.grover.audio.mdsp"
#define STATE_DIR "/data/vendor/grover-audio"
#define STARTING "starting"
#define VALIDATE_SECS 90

/* KOCO: A graceful stop of a ready DSP is not a failed start. */
static volatile sig_atomic_t stopping;

static void request_stop(int signal)
{
    (void)signal;
    stopping = 1;
}


static const struct nv_part {
    const char *name;
    const char *source;
    size_t bytes;
} nv[] = {
    { "modemst1", "mmcblk0p11", 1536 * 1024 },
    { "modemst2", "mmcblk0p12", 1536 * 1024 },
    { "fsc", "mmcblk0p14", 1024 },
    { "fsg", "mmcblk0p18", 1536 * 1024 },
};

static int copy_nv(int dst, const struct nv_part *p)
{
    char src[48], buf[16384];
    struct stat st;
    int in = -1, out = -1, ret = -1;
    snprintf(src, sizeof(src), "/dev/block/%s", p->source);
    in = open(src, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (in < 0 || fstat(in, &st) || !S_ISBLK(st.st_mode)) goto done;
    /* Recreate known files: no stale private data survives between snapshots. */
    if (unlinkat(dst, p->name, 0) < 0 && errno != ENOENT) goto done;
    out = openat(dst, p->name, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (out < 0) goto done;
    for (size_t left = p->bytes; left; ) {
        size_t chunk = left < sizeof(buf) ? left : sizeof(buf);
        ssize_t count = TEMP_FAILURE_RETRY(read(in, buf, chunk));
        if (count <= 0) goto done;
        if (TEMP_FAILURE_RETRY(write(out, buf, count)) != count) goto done;
        left -= count;
    }
    if (TEMP_FAILURE_RETRY(read(in, buf, 1)) != 0) goto done;
    ret = 0;
done:
    if (out >= 0 && close(out) != 0) ret = -1;
    if (in >= 0) close(in);
    if (ret) ALOGE("Snapshot failed for %s", p->name);
    return ret;
}

/* A reset before validation leaves this marker, so the next boot skips MDSP
 * automatically. Only the marker goes to /data; the NV copies stay in RAM. */
static int begin_attempt(void)
{
    int dir = open(STATE_DIR, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (dir < 0) return -1;
    int fd = openat(dir, STARTING, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) { int saved = errno; close(dir); errno = saved; return -1; }
    int ret = fsync(fd);
    int close_rc = close(fd);
    if (!ret && !close_rc) ret = fsync(dir);
    close(dir);
    return ret || close_rc ? -1 : 0;
}

static int mark_validated(void)
{
    int dir = open(STATE_DIR, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (dir < 0) return -1;
    int ret = unlinkat(dir, STARTING, 0);
    if (!ret) ret = fsync(dir);
    close(dir);
    return ret;
}

/* KOCO: Check a previous failure before copying NV; arm only in the holder. */
static int check_startup_guard(void)
{
    int dir = open(STATE_DIR, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (dir < 0) return -1;
    struct stat st;
    int rc = fstatat(dir, STARTING, &st, AT_SYMLINK_NOFOLLOW);
    const int err = errno;
    close(dir);
    if (rc < 0 && err == ENOENT) return 0;
    errno = rc == 0 ? EEXIST : err;
    return -1;
}

static int refuse_startup(int err)
{
    ALOGE("Refusing to power modem: startup guard: %s", strerror(err));
    property_set(DSP_PROP, err == EEXIST ? "guarded" : "failed");
    return 1;
}

static int snapshot(void)
{
    if (check_startup_guard()) return refuse_startup(errno);
    int dst = open(ROOT, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    struct statfs fs;
    if (dst < 0) return 1;
    if (fstatfs(dst, &fs) || fs.f_type != TMPFS_MAGIC) { close(dst); return 1; }
    for (unsigned i = 0; i < sizeof(nv)/sizeof(nv[0]); ++i) {
        if (copy_nv(dst, &nv[i])) { close(dst); return 1; }
    }
    close(dst);
    ALOGI("NV snapshots prepared in tmpfs");
    return property_set(RMT_PROP, "ready") != 0;
}

static int rmt_ready(void)
{
    struct server_lookup_args req = {
        .port_name = { .service = 0x0e, .instance = 1 },
        .lookup_mask = UINT32_MAX,
    };
    int fd = socket(AF_MSM_IPC, SOCK_DGRAM | SOCK_CLOEXEC, 0);
    if (fd < 0) return -1;
    int rc = ioctl(fd, IPC_ROUTER_IOCTL_LOOKUP_SERVER, &req);
    close(fd);
    return rc < 0 ? -1 : req.num_entries_found;
}

static int keep_online(void)
{
    const struct sigaction sigterm = { .sa_handler = request_stop };
    if (sigaction(SIGTERM, &sigterm, NULL) < 0) {
        property_set(DSP_PROP, "failed");
        return 1;
    }
    int found = 0, fd = -1;
    bool ready = false, validated = false, fault = false;
    for (unsigned i = 0; !stopping && i < 50; ++i) {
        found = rmt_ready();
        if (found != 0) break;
        usleep(100000);
    }
    if (stopping) return 0;
    if (found != 1) { ALOGE("RMT service lookup: %d", found); goto done; }
    /* Guard just the risky modem start, not snapshot or RMT setup. */
    if (begin_attempt()) return refuse_startup(errno);
    if (stopping) {
        /* The holder owns this marker and has not touched modem yet. */
        if (mark_validated()) ALOGE("Could not clear unused startup guard");
        return 0;
    }
    fd = open("/dev/subsys_modem", O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) { ALOGE("modem open: %s", strerror(errno)); goto done; }
    for (unsigned i = 0; !stopping && i < 80; ++i) {
        struct stat st;
        if (stat("/dev/snd/controlC0", &st) == 0 && S_ISCHR(st.st_mode)) {
            if (property_set(DSP_PROP, "ready") != 0) goto done;
            ready = true;
            ALOGI("MDSP reference acquired and ALSA card present");
            struct timespec start, now;
            if (clock_gettime(CLOCK_BOOTTIME, &start)) { fault = true; goto done; }
            while (!stopping) {
                if (rmt_ready() != 1) {
                    if (!stopping) {
                        fault = true;
                        ALOGE("RMT endpoint lost while modem was online");
                    }
                    goto done;
                }
                if (!validated) {
                    if (clock_gettime(CLOCK_BOOTTIME, &now)) { fault = true; goto done; }
                    if (now.tv_sec - start.tv_sec >= VALIDATE_SECS) {
                        if (mark_validated()) {
                            ALOGE("Could not disarm startup guard");
                            fault = true;
                            goto done;
                        }
                        validated = true;
                        ALOGI("Modem startup validated; guard disarmed");
                    }
                }
                sleep(validated ? 8 : 2);
            }
            goto done;
        }
        usleep(100000);
    }
    if (!stopping) ALOGE("ALSA control device did not appear");
done:
    if (fd >= 0 && close(fd) < 0) fault = true;
    if (stopping && !fault) {
        if (ready && !validated) {
            if (mark_validated()) ALOGE("Could not clear guard after graceful modem stop");
            else ALOGI("Ready modem stopped cleanly; startup guard cleared");
        }
        return 0;
    }
    property_set(DSP_PROP, "failed");
    return 1;
}

int main(int argc, char **argv)
{
    if (argc != 2) return 2;
    if (!strcmp(argv[1], "snapshot")) return snapshot();
    if (!strcmp(argv[1], "hold")) return keep_online();
    return 2;
}
