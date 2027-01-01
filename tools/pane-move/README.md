# Move Zonu's window fields once

Keep this tool outside the checkout being changed. Run it from the root of a clean, dedicated
feature branch at the agreed main commit. Use the project's Blood toolchain and Apple's Python 3.

    /usr/bin/python3 -u /path/to/pane-move/move.py --trial
    /usr/bin/python3 -u /path/to/pane-move/move.py

The trial stops after the rewrite, independent comparison, check and lint. It leaves the checkout
untouched. Both commands reject main and detached HEAD unless you pass `--allow-protected`.
The tool never commits. A second run on a split tree checks the tracked sources with Blood before
reporting zero changes.

Review `fields` against section 2 of the design. Each row names a destination and one App field.
Book and process fields stay in App. Later splits move intact. Resolve every missing, duplicate or
stale row in the external table before retrying.

The script copies tracked files into `~/zonu-shots/27-windows/move-…` and sets both scratch homes.
It gives all App fields fresh names. Blood's diagnostics suggest receiver expressions to try.
Only a clean compiler check with the fresh names certifies the uses. It also checks the split with
those markers, compares declaration and use counts, then independently flattens the marked text in
original field order. Uses include dot accesses and initializer keys, counting shorthand once.
Implicit defaults and inherited spread members are excluded.

Review each printed interleaving for evaluation order. The Pane initializer starts at the first
moved key. Unfamiliar calls or conflicting transfers across that boundary stop the run. Expect
one declaration per line, explicit App literals and simple local spreads.

The full run then renders the original and split versions in scratch, compares every file byte for
byte, and runs `blood test`. Use a quiet Mac. Each Blood command waits for an active speed run,
but the tool cannot pause a build if a measurement starts later. On a busy Mac, setting
`BLOOD_TEST_TIMEOUT_MS=120000` raises Blood's default test timeout. Tests with their own limits
may still time out.

## If it stops

Inspect the diagnostic and the printed scratch directory. It survives a failure, including any
`before/` and `after/` pictures already drawn. Check timed UI such as the removal toast on
`travel-recent`. Resolve the cause and rerun from a clean checkout. Remove the saved scratch
directory when finished with the evidence.

Only the final copy writes to the checkout, and it writes tracked Blood files only. That copy is
not atomic. After an interruption, inspect `git status` and `git diff`. If the only changes are
this tool's output, `git checkout .` from the root undoes them. It discards other unstaged edits too.

After a successful move, update the comment at `view/detail_dates.blood:85` by hand from
`a.month` to `a.pane.month`. The mechanical pass preserves comments verbatim.
