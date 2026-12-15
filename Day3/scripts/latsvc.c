// latsvc.c: simulated request loop with intermittent latency
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static double now_ms(void) {
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1e3 + t.tv_nsec / 1e6;
}
static void mark(int fd, const char *s) { if (fd >= 0) write(fd, s, strlen(s)); }
static void work(void) {                     /* about 2 ms of CPU: tune LOOPS if needed */
    volatile unsigned long x = 0;
    for (long i = 0; i < 1500000; i++) x += i * i;
}
static void save_state(int n) {              /* the hidden part: a synchronous 32 MB flush */
    static char buf[1 << 20];
    memset(buf, n & 0xff, sizeof buf);
    int fd = open("journal.dat", O_WRONLY | O_CREAT | O_TRUNC, 0644);
    for (int i = 0; i < 32; i++) write(fd, buf, sizeof buf);
    fsync(fd);
    close(fd);
}
static int cmp(const void *a, const void *b) {
    double d = *(const double *)a - *(const double *)b; return (d > 0) - (d < 0);
}
int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1000;
    int every = getenv("SAVE_EVERY") ? atoi(getenv("SAVE_EVERY")) : 50;
    int tm = open("/sys/kernel/tracing/trace_marker", O_WRONLY);
    double *lat = malloc(n * sizeof *lat);
    char m[80]; int slow = 0;
    for (int i = 1; i <= n; i++) {
        snprintf(m, sizeof m, "req %d start\n", i); mark(tm, m);
        double t = now_ms();
        work();
        if (every > 0 && i % every == 0) save_state(i);
        lat[i - 1] = now_ms() - t;
        snprintf(m, sizeof m, "req %d end %.1f ms\n", i, lat[i - 1]); mark(tm, m);
        if (lat[i - 1] > 20) { printf("SLOW req %d: %.1f ms\n", i, lat[i - 1]); slow++; }
        usleep(50000);                     /* about 20 requests per second */
    }
    qsort(lat, n, sizeof *lat, cmp);
    printf("requests=%d p50=%.1fms p90=%.1fms p99=%.1fms max=%.1fms slow=%d\n",
           n, lat[n / 2], lat[n * 90 / 100], lat[n * 99 / 100], lat[n - 1], slow);
    return 0;
}
