#!/usr/bin/perl
# Read an abi-dumper dump file and re-emit in a canonical form for
# cross-compiler parity diffing.
#
#   * Drops 'GccVersion' / 'ClangVersion' header metadata.
#   * Renames DIE numeric IDs to stable T0001, T0002, ... assigned by
#     structural traversal (sorted by symbol name, then DFS through
#     Return/Param/BaseType/Memb type chains) rather than by DWARF
#     offset. Two dumps describing the same ABI thus produce identical
#     output regardless of the compiler's DIE-emission order.
use strict;
use warnings;
use Data::Dumper;

$Data::Dumper::Sortkeys = 1;
$Data::Dumper::Indent   = 1;
$Data::Dumper::Terse    = 0;
$Data::Dumper::Useqq    = 0;

die "usage: normalize.pl <dump>\n" unless @ARGV == 1;
my $path = $ARGV[0];
local $/ = undef;
open(my $fh, "<", $path) or die "open $path: $!";
my $src = <$fh>;
close $fh;

my $VAR1;
$VAR1 = eval $src;
die "eval $path: $@" if $@;

delete $VAR1->{GccVersion};
delete $VAR1->{ClangVersion};

my %rename;
my $next = 0;
sub canon {
    my $id = shift;
    return $id unless defined $id && $id =~ /\A-?\d+\z/;
    return $rename{$id} //= sprintf("T%04d", $next++);
}

# Visit each type once, in a structurally-determined order. Each visit
# canonicalises this type's ID first, then recurses on referenced IDs.
my $types = $VAR1->{TypeInfo} // {};
my %visited;
sub visit_type {
    my $id = shift;
    return unless defined $id && $id =~ /\A-?\d+\z/;
    return if $visited{$id}++;
    canon($id);
    my $t = $types->{$id};
    return unless ref $t eq 'HASH';
    visit_type($t->{BaseType}) if exists $t->{BaseType};
    if (ref $t->{Memb} eq 'HASH') {
        for my $pos (sort { $a <=> $b } keys %{$t->{Memb}}) {
            my $m = $t->{Memb}{$pos};
            visit_type($m->{type}) if ref $m eq 'HASH' && exists $m->{type};
        }
    }
}

# Symbols sorted by ShortName for a deterministic entry order. Within a
# symbol, walk Return then Params in positional order.
my $syms = $VAR1->{SymbolInfo} // {};
my @sym_ids = sort { ($syms->{$a}{ShortName} // '') cmp ($syms->{$b}{ShortName} // '') }
              keys %$syms;
for my $sid (@sym_ids) {
    canon($sid);
    my $s = $syms->{$sid};
    visit_type($s->{Return}) if exists $s->{Return};
    if (ref $s->{Param} eq 'HASH') {
        for my $pos (sort { $a <=> $b } keys %{$s->{Param}}) {
            my $p = $s->{Param}{$pos};
            visit_type($p->{type}) if ref $p eq 'HASH' && exists $p->{type};
        }
    }
}

# Sweep up any types not reachable through SymbolInfo (rare but harmless),
# ordered by Name for determinism.
my @leftover = sort {
    ($types->{$a}{Name} // '') cmp ($types->{$b}{Name} // '')
} grep { !$visited{$_} } keys %$types;
visit_type($_) for @leftover;

# Rewrite all DIE-id occurrences (hash keys + id-valued attributes).
sub rewrite_die_keyed_hash {
    my $h = shift;
    return unless ref $h eq 'HASH';
    my %new;
    for my $k (keys %$h) {
        $new{canon($k)} = $h->{$k};
    }
    %$h = %new;
}
rewrite_die_keyed_hash($syms);
rewrite_die_keyed_hash($types);

for my $s (values %$syms) {
    next unless ref $s eq 'HASH';
    $s->{Return} = canon($s->{Return}) if exists $s->{Return};
    if (ref $s->{Param} eq 'HASH') {
        for my $p (values %{$s->{Param}}) {
            $p->{type} = canon($p->{type}) if ref $p eq 'HASH' && exists $p->{type};
        }
    }
}
for my $t (values %$types) {
    next unless ref $t eq 'HASH';
    $t->{BaseType} = canon($t->{BaseType}) if exists $t->{BaseType};
    if (ref $t->{Memb} eq 'HASH') {
        for my $m (values %{$t->{Memb}}) {
            $m->{type} = canon($m->{type}) if ref $m eq 'HASH' && exists $m->{type};
        }
    }
}

print Dumper($VAR1);
