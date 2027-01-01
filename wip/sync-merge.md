# Where #155 meets #87 (d6b2de58) and sync/join-copies (c144fe15)
Notes for whoever goes on, not for merging. From reading both and from half a practice merge, whose result was never built or tested.

Words: `git show d6b2de58:core/sync_words.blood > /tmp/in.blood`, then `python3 wip/sync-words.py /tmp/in.blood core/sync_words.blood` puts the texts of #155 in all nine languages into theirs. The seven further languages are machine-made and unread.

## d6b2de58: seven files conflict
- core/deeds.blood: their body of App.is_still, without `priv`.
- core/sync_words.blood: run sync-words.py on theirs.
- sync/examples.blood, examples_tests.blood, vectors/README.md: theirs.
- sync/engine.blood: struct: their `clears` goes (it is Replica.clears here), `puts` stays; regroups/is_back come and go again with join-copies. `heed`, `clear_examples`, `settled` use e.replica.clears; `settled` marks dirty. `strange` is theirs plus `if r.clears { leave_examples }`. `settle` begins with align_successors.
- sync/sidecar.blood: READS 4 (theirs), our LAYOUT.

## c144fe15
- sidecar: LAYOUT 3 with `since`, then `ungrouped`, at the end after the entities. Keep `clears` (ours), next free number (5, or after #148's own 3).
- engine: is_based, follow_since, `ask` keeps the book before the first answer: goes through our `keep` (Option seal, `puts`). `pulled` uses meet().
- Check: withdraw() with `since` and `ungrouped` in a cancelled Restore (the red Today test does).
