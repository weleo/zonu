#!/bin/bash
# Lists every tracked file that has "ding" in its text or its path, as TSV:
#   ./docs/zonu/inventory.sh [REF...]          each REF is a commit, branch or tree, otherwise HEAD
#   ./docs/zonu/inventory.sh --left [REF]      only the names that rename.md doesn't allow. Ends with 1 if there are any
#
# A file has up to two rows. "name" is the app's name: Ding, ding.app, ding_menu, DING_HOME, DingVersion, ding-gules.
# "other" is a word that only contains the letters, such as landing or Paddington. Read its last column once: a name
# that stands there is a mistake in this script. Lettering inside pictures can't be seen from here.
# Works with the bash 3.2, git and perl of macOS. It only reads what is committed.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

list() { # REF
  local id short
  id=$(git rev-parse --verify --quiet "$1^{tree}") || { echo "No such commit or branch: $1" >&2; return 1; }
  short=$(git rev-parse --short=7 "$1")
  # Paths first, then "path NUL line NUL text" for each line. No match at all is fine and not an error.
  { git ls-tree -r -z --name-only "$id" | perl -0ne 'chomp; print "P\0$_\0" if /ding/i'
    { git grep -z -n -I -i -e ding "$id" -- || [ $? = 1 ]; } | perl -ne 'chomp; s/^[^:]*://; print "T\0$_\0"'
  } | REF=$1 ID=$short perl -0 -e '
    use strict; use warnings;
    # Before the name stands no letter, or the end of an escape: \nding and %2Fding are names. After it no small letter.
    my $start = qr/(?:(?<![A-Za-z])|(?<=\\[nrt])|(?<=%[0-9A-Fa-f]{2}))/;
    my $name = qr/${start}(?:dings?|DINGS?)(?![a-z])|(?<![A-Z])Dings?(?![a-z])/;
    my (%f, @order);
    my $file = sub { my $p = shift; push @order, $p unless $f{$p}; $f{$p} ||= { path => "-" } };
    my $scan = sub { my ($text, $hit) = @_;
      while ($text =~ /ding/ig) {
        my ($at, $end) = ($-[0], $+[0]);
        my $before = substr($text, 0, $at); my ($head) = $before =~ /([A-Za-z0-9_]*)$/; my ($tail) = substr($text, $end) =~ /^([A-Za-z0-9_]*)/;
        pos($text) = $at; my $is = $text =~ /\G$name/ ? "name" : "other"; pos($text) = $end;
        # In \nding the n belongs to the escape and not to the word.
        $head = "" if $is eq "name" && $before =~ /\\[nrt]$/;
        $hit->($is, $head . substr($text, $at, 4) . $tail);
      } };
    local $/ = "\0";
    while (defined(my $kind = <STDIN>)) {
      chomp $kind; chomp(my $path = <STDIN>); my $e = $file->($path);
      if ($kind eq "P") { $scan->($path, sub { $e->{path} = "yes" if $_[0] eq "name" }); next }
      chomp(my $line = <STDIN>); chomp(my $text = <STDIN>);
      $scan->($text, sub { my ($is, $word) = @_; my $r = $e->{$is} ||= { n => 0, lines => [], words => {} };
        $r->{n}++; push @{$r->{lines}}, $line unless @{$r->{lines}} && $r->{lines}[-1] == $line; $r->{words}{$word}++ });
    }
    my $spans = sub { my @out; for my $l (@_) { if (@out && $out[-1][1] == $l - 1) { $out[-1][1] = $l } else { push @out, [$l, $l] } }
      join ",", map { $_->[0] == $_->[1] ? $_->[0] : "$_->[0]-$_->[1]" } @out };
    for my $p (sort @order) { my $e = $f{$p};
      for my $is ("name", "other") { my $r = $e->{$is};
        next unless $r || ($is eq "name" && $e->{path} eq "yes");
        $r ||= { n => 0, lines => [], words => {} };
        my $w = $r->{words};
        print join("\t", $ENV{REF}, $ENV{ID}, $is, $p, $is eq "name" ? $e->{path} : "-", $r->{n}, $spans->(@{$r->{lines}}) || "-",
          join(" ", sort { $w->{$b} <=> $w->{$a} || $a cmp $b } keys %$w) || "-"), "\n" } }
  '
}

head=$'ref\tcommit\tkind\tpath\tname_in_path\tcount\tlines\twords'
if [ "${1:-}" = --left ]; then
  plan=docs/zonu/rename.md
  # The lines between the two marks in rename.md: the most names a file may have, or * for any number, then its path.
  # A path that ends in / stands for everything below it.
  allowed=$(sed -n '/^<!-- allowed -->$/,/^<!-- end of allowed -->$/p' "$plan" | grep -E '^(\*|[0-9]+) ') || { echo "No list of what is allowed in $plan" >&2; exit 2; }
  found=$(list "${2:-HEAD}")
  left=$(printf '%s\n' "$found" | ALLOWED=$allowed perl -F'\t' -ane '
    BEGIN { for (split /\n/, $ENV{ALLOWED}) { my ($n, $p) = split / +/; push @a, [$n, $p] } }
    next unless @F > 5 && $F[2] eq "name";
    my ($ok) = grep { $_->[1] =~ m{/$} ? index($F[3], $_->[1]) == 0 : $_->[1] eq $F[3] } @a;
    print unless $ok && ($ok->[0] eq "*" || $F[5] <= $ok->[0])')
  [ -z "$left" ] || { printf '%s\n%s\n' "$head" "$left"; exit 1; }
  echo "Only the names that are allowed are left."
  exit
fi

[ $# -gt 0 ] || set -- HEAD
# All of them first, so that a REF that isn't there gives an error and not half a list.
all=; for ref in "$@"; do one=$(list "$ref"); all="$all$one"$'\n'; done
printf '%s\n%s' "$head" "$all" | sed '/^$/d'
