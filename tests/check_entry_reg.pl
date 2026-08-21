#!/usr/bin/perl
# Assert that a dumped symbol's parameters use the expected registers.
#
#   usage: check_entry_reg.pl <dump> <symbol> <pos>=<reg> [<pos>=<reg> ...]
#
# Exits non-zero (and prints the mismatch) if any parameter is absent or
# recorded in a register other than the expected one.
use strict;
use warnings;

die "usage: $0 <dump> <symbol> <pos>=<reg>...\n" if @ARGV < 3;
my ($path, $sym, @want) = @ARGV;

local $/;
open(my $fh, "<", $path) or die "open $path: $!";
my $src = <$fh>;
close $fh;

my $VAR1;
$VAR1 = eval $src;
die "eval $path: $@" if $@;

my ($info) = grep { ($_->{ShortName} // $_->{MnglName} // "") eq $sym }
             values %{$VAR1->{SymbolInfo} // {}};
die "symbol '$sym' not found in $path\n" unless $info;

my $reg = $info->{Reg} // {};
my $fail = 0;
for my $w (@want) {
    my ($pos, $exp) = split /=/, $w, 2;
    my $got = $reg->{$pos};
    if (!defined $got || $got ne $exp) {
        printf STDERR "FAIL: %s arg %s: expected %s, got %s\n",
            $sym, $pos, $exp, (defined $got ? $got : "(none)");
        $fail = 1;
    }
}
exit($fail ? 1 : 0);
