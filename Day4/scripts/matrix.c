// matrix.c: sum a 4096 x 4096 int matrix by rows or by columns, 10 times
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define N 4096
int main(int argc, char **argv) {
    int bycol = argc > 1 && strcmp(argv[1], "col") == 0;
    int *m = malloc(sizeof(int) * N * N);
    for (long i = 0; i < (long)N * N; i++) m[i] = i & 7;
    long sum = 0;
    for (int rep = 0; rep < 10; rep++)
        for (int a = 0; a < N; a++)
            for (int b = 0; b < N; b++)
                sum += bycol ? m[(long)b * N + a] : m[(long)a * N + b];
    printf("%s sum=%ld\n", bycol ? "col" : "row", sum);
    return 0;
}
