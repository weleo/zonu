# Move Zonu's window fields once

Keep this directory outside the checkout doing the move. From the root of a clean, dedicated
branch at the merge commit, run `/usr/bin/python3 -u /path/to/pane-move/move.py`. Run it
again on the result for the no-op check. Only the resulting Blood diff belongs in the PR.
Use a quiet Mac with the project's Blood toolchain. Never overlap the speed benchmark.

Review `fields` against section 2 of the design. Each line is a destination and a field name.
Book and process fields stay in App. Fields to be split later move intact. If the inventory
differs, decide each addition or removal, edit the external table and rerun. No fallback.

The script copies tracked files to scratch under `~/zonu-shots/27-windows`, sets both scratch
homes and renders the baseline. It gives **all** App fields fresh names. Blood's unknown-field
diagnostics suggest receiver expressions to try within a function. Only a clean compiler pass
with the fresh names certifies those uses. It checks the split with the same markers, compares
per-field counts (dot uses and explicit initializer keys, including shorthand), then independently
flattens the marked text in the original field order. Implicit defaults and fields inherited
through spreads are not counted as explicit uses.

Review every printed interleaving for evaluation order. The Pane initializer starts at the first
moved key. Unfamiliar expressions or conflicting transfers across that boundary stop the run.
A spread overriding window fields must use a local so the base is evaluated once.
Expect one declaration per line and explicit App literals. Unresolved diagnostics, unfamiliar
syntax, differing counts, failed checks or different pictures stop the move. Inspect the named
site and adjust the tool before retrying. The checkout receives the diff only after check, lint,
all tests and byte comparison of the two screenshot directories pass.
