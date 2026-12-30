# Ding on an iPhone, to try it out

The smallest Ding that can run on an iPhone, to find out whether typing and scrolling feel right. One list with 200
made-up to-dos. No sync, no reminders, no files, no App Store. It keeps its own data and knows nothing of the to-dos on the Mac.

## Put it on your iPhone

You need this Mac, an iPhone with iOS 17.4 or newer, a cable and a free Apple account.

1. Install **Xcode** from the App Store. Open it once, agree to its terms and let it install the **iOS** part.
2. Open `phone/Ding.xcodeproj`. If Xcode offers to update the project's settings, say no.
3. In Xcode's settings, under **Accounts** (or **Apple Accounts**), sign in with your Apple account.
4. Click **Ding** at the top of the list on the left, then the target **Ding**, then **Signing & Capabilities**. Leave
   "Automatically manage signing" on and choose your name with **(Personal Team)** as the team. If Xcode says that the bundle
   identifier isn't available, change it to anything else, such as `local.ding.phone.test2`.
5. Connect the iPhone, unlock it and tap **Trust**.
6. On the iPhone, turn on Settings → Privacy & Security → **Developer Mode**. It restarts. The switch only shows up
   once Xcode has seen the iPhone.
7. In Xcode, choose your iPhone at the top of the window and press ⌘R.
8. If the iPhone says that the developer isn't trusted: Settings → General → VPN & Device Management → your account → Trust.
   Then press ⌘R again.

With a free account the app opens for 7 days. ⌘R renews it and keeps the to-dos. Xcode writes your team into
`project.pbxproj`: please don't commit that.

Without an iPhone, choose a simulator in step 7. Steps 3 to 6 and 8 aren't needed then.

## What to try

Turn silent mode off first, or the bell stays quiet.

1. **Type.** Tap "Add a to-do", type "Call Grandma tomorrow" and press return. The date is understood. Then one with an ü.
   Make a typo on purpose, to see what autocorrect does.
2. **Scroll.** Swipe through the list, slowly and fast. Stop it with a finger.
3. **Tick.** Tap a box and listen.
4. **Write a note.** Tap "Write a note with several lines", then the yellow paper. Type a few lines, and paste
   some that you copied elsewhere. Then tap the button at the top right. The small arrow at the bottom left closes the to-do.
5. **Close and open.** Type half a to-do, swipe the app away and open it again. All of it should still be there.

The field at the top is drawn by Blood, with an invisible one of the system behind it. The note is a text view of the system.
If the note feels right and the field doesn't, that is worth knowing: it says where the work would be.

## How it's made

| File | What's in it |
| ---- | ------------ |
| `state.blood` | What the phone keeps and does: open, save, the note, the made-up to-dos. Draws nothing |
| `page.blood` | What the phone shows: the Mac's list without the sidebar, and the open to-do over it |
| `bridge.blood` | The functions the app calls. The only place where Ding and the iPhone meet |
| `host.m` | The app around it, on top of Blood's own iPhone host: the note, autocorrect, sounds, pictures |
| `build.sh` | Builds Ding's part. Xcode runs it by itself. `phone/build.sh check` checks, lints and tests it without Xcode |

`core/` and `view/` are the Mac's own. The only thing they know of the phone is `App.touch`. For SwiftUI instead of Blood's
drawing, `page.blood` and `bridge.blood` would go, and `state.blood` and `core/` would stay.

The phone is built with Blood 0.0.28, the Mac app still with 0.0.26: only since 0.0.28 do lists glide on after a swipe.
`package.blood` and `package.lock` here belong to the phone alone. `build.sh` gets that Blood if it isn't there.
