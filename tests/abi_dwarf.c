/* Regression input for clang/gcc DWARF parity.
 *
 *   Rec.v       exercises DW_TAG_subrange_type. clang emits DW_AT_count,
 *               gcc emits DW_AT_upper_bound. abi-dumper must accept both.
 *   enum E      has a negative enumerator. clang encodes the value as
 *               DW_FORM_sdata, gcc as DW_FORM_data1. eu-readelf renders
 *               sdata as "N (N)" (a leading value plus a parenthesised
 *               duplicate); abi-dumper must strip the duplicate so the
 *               stored enumerator value is the integer, not a string.
 */

typedef struct {
    int  v[4];
    char name[32];
} Rec;

enum E {
    E_A = -1,
    E_B = 0,
    E_C = 1
};

Rec g_rec;

int api_use_rec(Rec *p) {
    return p->v[0] + p->name[0];
}

int api_use_enum(enum E e) {
    return (int)e;
}
