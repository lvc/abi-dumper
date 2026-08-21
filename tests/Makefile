# Regression test: clang and gcc must produce identical abi-dumper
# output (modulo DIE numeric IDs) for the same source. Guards two DWARF
# encodings clang emits that abi-dumper 1.4 mis-parses:
#   * DW_AT_count on a subrange_type (clang) vs DW_AT_upper_bound (gcc):
#     fixed-size arrays must render with element count and full byte
#     size, e.g. int[4] size 16, not int[] size 8.
#   * DW_FORM_sdata enumerator values (clang for all values; gcc for
#     negatives): the stored enumerator must be a bare signed integer,
#     not the literal eu-readelf string 'RAW (SIGNED)'.
#
# Usage:
#   make            # run the test
#   make clean      # remove the build tree
#   make CLANG=clang-19 GCC=gcc-13   # override compilers

CLANG = clang
GCC   = gcc

# Each variant builds to its own directory, but the .so filename is the
# same in every directory ('libabi_dwarf.so'). abi-dumper derives
# LibraryName from basename(realpath(input)), so the dumps end up with
# identical LibraryName / Symbols-hash keys regardless of compiler — no
# post-processing of those fields needed.
VARIANTS := clang-dwarf-4 clang-dwarf-5 gcc-dwarf-4 gcc-dwarf-5
NORMS    := $(VARIANTS:%=build/%/abi.norm)

test: $(NORMS) loclists
	diff -u build/gcc-dwarf-4/abi.norm build/clang-dwarf-4/abi.norm
	diff -u build/gcc-dwarf-5/abi.norm build/clang-dwarf-5/abi.norm
	@echo "PASS: clang and gcc produce identical normalised abi-dumper output at DWARF 4 and 5"

build/clang-%/libabi_dwarf.so: abi_dwarf.c
	@mkdir -p $(@D)
	$(CLANG) -g$* -O0 -shared -fPIC -o $@ $<

build/gcc-%/libabi_dwarf.so: abi_dwarf.c
	@mkdir -p $(@D)
	$(GCC) -g$* -O0 -shared -fPIC -o $@ $<

# Dump and normalise are uniform across variants.
build/%/abi.dump: build/%/libabi_dwarf.so
	perl ../abi-dumper.pl $< -o $@ -lver 0

build/%/abi.norm: build/%/abi.dump normalize.pl
	perl normalize.pl $< >$@

# Regression test: a parameter whose DWARF 5 .debug_loclists location
# spans several PC ranges must be reported in its function-entry (ABI)
# register, not a register it is later moved to. Needs an optimised,
# DWARF-5 build so the location list has more than one range.
build/loclists/libloclists_entry.so: loclists_entry.c
	@mkdir -p $(@D)
	$(GCC) -Og -gdwarf-5 -shared -fPIC -o $@ $<

build/loclists/abi.dump: build/loclists/libloclists_entry.so
	perl ../abi-dumper.pl $< -o $@ -lver 0

loclists: build/loclists/abi.dump check_entry_reg.pl
	perl check_entry_reg.pl $< probe 0=rdi 1=rsi
	@echo "PASS: .debug_loclists parameters use their ABI entry registers"

clean:
	rm -rf build

.PHONY: test clean loclists
