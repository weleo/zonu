# The old address

Zonu was called Ding until 0.1.0, and Ding had an address of its own. `vercel.json` forwards everything there to
[zo.nu](https://zo.nu), each page to the same page there, except `/Ding.dmg`. That file stays what it always was and is never replaced by Zonu's.

Nothing uses this yet, and no script does it. It goes online by hand, once zo.nu works and Leonard says so.

1. Make an empty folder **outside of this repository**, so that no link to the old Vercel project is left in here. Put this
   `vercel.json` into it, and the original image as `Ding.dmg`: `~/.ding-releases/dmg/Ding-0.1.0.dmg`.
2. `shasum -a 256 Ding.dmg` has to say `bab7ac9cbc9bf573f9575923f011cda91bccca861609fd809cea6372f008ddf1`.
3. In that folder: `vercel link --project ding`, then `vercel deploy` for a preview.
4. Look at the preview, signed in at Vercel: `/` and `/releases/` lead to zo.nu, and `/Ding.dmg` still has the checksum
   from step 2. Nobody has tried the pattern on Vercel yet.
5. `vercel deploy --prod`, and look at the old address in the same way.

To undo it: `vercel rollback` in that folder.

The forwarding is permanent (308). That tells search engines that zo.nu is the site now, and not a second one beside it.
Browsers remember it, so it can't be taken back everywhere: do this only when zo.nu is online and right.
