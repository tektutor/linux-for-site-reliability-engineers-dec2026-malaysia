// pricing.c: simulated pricing engine with CPU hotspots. Build with -DFAST for the optimised version
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define NPROD 200000
#define NORD  20000
struct product { unsigned id; char name[24]; double price; };
static struct product *catalog;

static int cmp_id(const void *a, const void *b) {
    unsigned x = ((const struct product *)a)->id, y = ((const struct product *)b)->id;
    return (x > y) - (x < y);
}
__attribute__((noinline)) struct product *find_product(unsigned id) {
#ifdef FAST
    struct product key = { .id = id };
    return bsearch(&key, catalog, NPROD, sizeof *catalog, cmp_id);
#else
    for (int i = 0; i < NPROD; i++)               /* linear search */
        if (catalog[i].id == id) return &catalog[i];
    return NULL;
#endif
}
__attribute__((noinline)) void build_label(char *out, const struct product *p) {
    snprintf(out, 64, "%s:%.2f", p->name, p->price);
#ifdef FAST
    for (size_t i = 0, n = strlen(out); i < n; i++)
#else
    for (size_t i = 0; i < strlen(out); i++)      /* strlen on every iteration */
#endif
        if (out[i] == '_') out[i] = ' ';
}
__attribute__((noinline)) double apply_discount(double price, unsigned qty) {
    return qty > 10 ? price * 0.95 : price;
}
int main(void) {
    catalog = malloc(NPROD * sizeof *catalog);
    for (unsigned i = 0; i < NPROD; i++) {
        catalog[i].id = i * 7 + 3;
        snprintf(catalog[i].name, sizeof catalog[i].name, "product_%u", i);
        catalog[i].price = 1.0 + (i % 1000) * 0.25;
    }
    srand(42);
    double total = 0; char label[64];
    for (int o = 0; o < NORD; o++) {
        unsigned id = (rand() % NPROD) * 7 + 3;
        struct product *p = find_product(id);
        for (int r = 0; r < 50; r++) build_label(label, p);   /* 50 receipt lines */
        total += apply_discount(p->price, rand() % 20);
    }
    printf("orders=%d total=%.2f last=%s\n", NORD, total, label);
    return 0;
}
