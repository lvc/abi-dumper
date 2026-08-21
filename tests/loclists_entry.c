/* Regression fixture for DWARF 5 .debug_loclists parameter registers.
 *
 * On System V AMD64, p arrives in %rdi and n in %rsi. p must survive the
 * call to ext(), so under -Og gcc keeps it live across the loop in a
 * callee-saved register -- emitting a location list whose first range is
 * the entry register (%rdi) and whose later ranges are elsewhere.
 * abi-dumper must report the entry register, not a later range. */
struct S { long a; long b; };
extern long ext(long);

long probe(struct S *p, long n) {
    long acc = 0;
    for (long i = 0; i < n; i++)
        acc += ext(p->a + i);
    return acc + p->b;
}
