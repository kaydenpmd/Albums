# Albums' history

What was tried, decided and left open, with dates. CLAUDE.md says what's true now. New history goes at the end, under a dated heading.

## 27 Nov 2026, fixes from the plugin reviews

The SwiftUI Pro and Swift Concurrency Pro reviews of 27 Nov 2026 (`C:\Users\links\Repos\Kayden's PC\reviews\2026-11-27-plugin-reviews.md`, sections albums-swiftui and albums-concurrency) confirmed findings that were fixed on the branch `review-fixes`, one commit each, plus one commit from a cleanup pass with Claude Code's simplify skill:

- A library write that failed was dropped by `assertionFailure`, which does nothing in the Release builds CI makes, so Add Album closed and the share sheet said Added to Albums while `Library.json` kept the old library. Writes now throw, `albums` changes only after the file does, Add Album and the share sheet show the system's description of the error, and `LibraryFile` logs it. It also logs a write that goes ahead without file coordination. A failed delete leaves the album in the grid with no message, because a message would be new wording and the design library has no reference for it.
- VoiceOver heard nothing when an add failed or a share finished. Add Album announces its problem text each time it shows one, and the share sheet announces its status line, both in the words on screen. The first version announced when the problem's text changed, which missed a problem that repeats, and the cleanup pass caught it. With VoiceOver on, only Done closes the share sheet, and Done and Cancel now close it at once. The review also offered waiting for the announcement to finish, which needs a timeout in case the announcement never comes.
- A paste that finished after Cancel still saved the album. The paste task is now kept in `lookupTask`, it checks for cancellation after the clipboard read, and a lookup cancels any paste still reading. The SwiftUI review also suggested showing the spinner during the read. It wasn't added, and nothing on screen changed.
- `AlbumActions.swift`'s doc comment called the owner's screenshot iOS 26. It was iOS 27.2, and the item left CLAUDE.md's Open list with this code change, as planned.

Left for the owner: whether a failed delete should say so on screen, and whether the share sheet's Couldn't Save announcement should also read the reason. Both need wording the owner approves. The review's fifth confirmed finding, `LibraryView` filtering and sorting the library twice per body pass, wasn't part of this work.

## 28 Nov 2026, the owner's choices and build 19

Asked about the fixes on 28 Nov 2026, the owner chose "OK all six", which covered two of Albums' fixes. A failed delete leaves the album in the grid with no message, and with VoiceOver on, the share sheet waits for Done. The owner wasn't asked whether the share sheet's Couldn't Save announcement should also read the reason, so that is still the owner's to decide.

A manual run of build-ipa.yml built `review-fixes` at e69c0ff as 1.0 (19), with no compiler warnings. The branch then went to main unchanged, so the release is the build that was checked: v1.0-b19, with e69c0ff's message as its notes. The publish job added it to Kayden's Source through a commit to Ammy's repo, and the live listing offered it the same evening. Nobody has seen it on a device yet.

## 6 Dec 2026, the source moves to its own repository

A session in Tuner asked to give Tuner's CI a deploy key on Ammy's repository, as Albums has. The owner asked for the source to leave Ammy's repository instead: "decenter from ammy's repository. give everything its own copy of whatever this thing is or make a repo just for it". Kayden's Source moved to a private repository, kaydenpmd/apps, the owner's choice: "if there's no real reason to make it public, go private. less clutter on my public github". The owner moves the site's domain in Cloudflare.

Albums' publish job now checks out kaydenpmd/apps and runs its `build_source.py`. `SOURCE_DEPLOY_KEY` here holds a new key, "Albums CI: publish to source.json" on kaydenpmd/apps, made the same day and checked from the PC: it could push to kaydenpmd/apps and couldn't push to Ammy's repository. The key of 25 Oct 2026 on Ammy's repository is no longer used.

The same session found 22 files here whose only change since 28 Nov 2026 was Windows line endings, and put them back as committed. `CLAUDE.md` kept its one real change, the public-facing text rule of 5 Dec 2026.

## 6 Dec 2026: the recheck against the current rules

The recheck left CLAUDE.md with only the rules and what is true now. The history it held is below, moved from CLAUDE.md with the owner's words as they were. This file already had some of that history, such as the deploy key of 25 Oct 2026, and it isn't repeated.

**Music's colour.** iOS 27.2 took the pink-red out of the Music app, from its beta 4 of 13 Oct 2026. Its icon went black and white, and its highlights went to the system's default blue. The owner on 24 Oct 2026: "they actually changed apple music to monochrome recently", "and this means inside the app will use default blue accents instead of red", and of the icon, "make sure 60% smoothing on corners".

**The album page.** Albums had an album page with a big cover, the tracks and Play until the owner had it removed on 27 Oct 2026. Its cover in the style of iOS 27, edge to edge and faded into the page, had gone on 25 Oct 2026. CLAUDE.md keeps the owner's words about that cover. It also said then that Apple's own rules discourage altering album art, without naming the rule.

**The long-press menu.** On 1 Nov 2026 the plan for the menu copied Music's items, and the owner said "i'm not saying copy the buttons just the design. only have what makes sense for the library management aspect of albums". The owner also said "a tap on the main card in the long-press menu can definitely open the content full-screen", which is why the card opens the album through UIKit's context menu.

**The README and the listing.** Until 5 Dec 2026 the README and the listing's subtitle and description were the owner's to write, by the global rule of the time. Commit `0a78c3a` applied that here on 3 Nov 2026, and took out the README's text and the listing's subtitle and description, which Claude had written.

**The first install.** On 25 Oct 2026 it stopped at the free account's three active apps: SideStore, Ammy and Tails.
