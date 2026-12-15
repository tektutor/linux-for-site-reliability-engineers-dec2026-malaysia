// logsvc.c: simulated log-processing service. Prints throughput every 5 s.
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static const char *levels[] = { "INFO", "WARN", "ERROR", "DEBUG" };

/* make_line simulates reading one line of input */
__attribute__((noinline)) static void make_line(char *b, size_t n, unsigned i) {
    snprintf(b, n, "2026-12-10T10:%02u:%02u.%03u host%u app[%u]: %s user=%u order=%u latency_ms=%u",
             (i / 60) % 60, i % 60, i % 1000, i % 8, 1000 + i % 50, levels[i % 4],
             i % 9973, i * 7 % 100000, i % 500);
}
__attribute__((noinline)) static int parse_line(const char *line, unsigned *lat) {
#ifdef FIXED
    static regex_t re; static int ready;
    if (!ready) { regcomp(&re, "latency_ms=([0-9]+)", REG_EXTENDED); ready = 1; }
#else
    regex_t re;
    regcomp(&re, "latency_ms=([0-9]+)", REG_EXTENDED);
#endif
    regmatch_t m[2];
    int ok = regexec(&re, line, 2, m, 0) == 0;
    if (ok) *lat = (unsigned)atoi(line + m[1].rm_so);
#ifndef FIXED
    regfree(&re);
#endif
    return ok;
}
static int cmp(const void *a, const void *b) {
    unsigned x = *(const unsigned *)a, y = *(const unsigned *)b; return (x > y) - (x < y);
}
int main(void) {
    char line[256]; unsigned lat[1000]; unsigned long total = 0, i = 0;
    time_t last = time(NULL);
    for (;;) {
        for (int k = 0; k < 1000; k++) { make_line(line, sizeof line, i++); parse_line(line, &lat[k]); }
        qsort(lat, 1000, sizeof lat[0], cmp);
        total += 1000;
        if (time(NULL) - last >= 5) {
            printf("lines/s=%lu p99_latency_ms=%u\n", total / 5, lat[989]); fflush(stdout);
            total = 0; last = time(NULL);
        }
    }
}
