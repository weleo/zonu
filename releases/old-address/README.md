# The old address

Zonu was called Ding until 0.1.0, and Ding had an address of its own. `vercel.json` forwards what was there to
[zo.nu](https://zo.nu), each page and file to the same one there and in one step, and the pages that are new since. `/Ding.dmg` stays
what it always was and is never replaced by Zonu's. Any other address still doesn't exist: a 404 is the truth, and a redirect to
the opening page wouldn't be.

The live old address keeps the path and query when it forwards, except for the original `/Ding.dmg`.
On zo.nu the rules for `index.html`, missing slashes, `/ding.js` and `/img/ding.m4a` take visitors the rest of the way.
Unknown paths reach a 404 there. `./site/live.sh --old` checks each hop and the original disk image.

Only the old project can remove those extra hops and return a 404 directly. To do that, replace its catch-all
redirect with the explicit list in this folder and keep the original image. The rehearsal requires these
one-step rules. Changing the old project is a separate, manually approved publication.

1. `./site/rehearse.sh` tries these rules on this Mac, together with those of the new website.
2. Make an empty folder **outside of this repository**, so that no link to the old Vercel project is left in here. Put this
   `vercel.json` into it, and the original image as `Ding.dmg`: `~/.ding-releases/dmg/Ding-0.1.0.dmg`.
3. `shasum -a 256 Ding.dmg` has to say `bab7ac9cbc9bf573f9575923f011cda91bccca861609fd809cea6372f008ddf1`.
4. `./site/live.sh` says that zo.nu is as it should be.
5. In that folder: `vercel link --project ding`, then `vercel deploy` for a preview. Look at it, signed in at Vercel: `/` and
   `/releases/` lead to zo.nu, `/x` says 404, and `/Ding.dmg` still has the checksum from step 3.
6. `vercel deploy --prod`, and then `./site/live.sh --old` asks for every address in the list.

To undo it: `vercel rollback` in that folder.

The forwarding is permanent (308). That tells search engines that zo.nu is the site now, and not a second one beside it.
Browsers remember it, so it can't be taken back everywhere: do this only when zo.nu is online and right.
Neither the live redirects nor the original `/Ding.dmg` send an `X-Robots-Tag` header.
