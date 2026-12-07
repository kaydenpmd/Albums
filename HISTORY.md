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

**What the recheck found and changed.** One agent each checked the notes, the code, and what people see and hear. The record is "Checked against" in CLAUDE.md.

**The notes.** CLAUDE.md went from 11.1 to 10.3 KB, and its history moved here. Vale's notes config found 3 errors and 12 warnings in it before and 0 errors and 3 warnings after. On 6 Dec 2026 the live listing had no subtitle, an empty description and build 19. The release notes of v1.0-b19, b6 and b5 have no Vale errors, and they stay as published.

**The code.** These changes are on branch `recheck-2026-12-06`, and CI built them without a warning:
- `Shared/LogFile.swift` is Tuner's log file, changed so the app and the share extension can share one `albums.log` in the App Group container. Each line has the name of the process that wrote it, the file is opened with `O_APPEND`, and the extension writes its last lines to disk before it closes. Every `os.Logger` call goes through it, and each line still goes to the system log. New lines cover what each screen shows, every button, the long-press menu, Share and its outcome, the library's reads and writes, each lookup with its status, size and time, each cover download, and the share extension from start to close. A deleted log file is made again, as in Tuner's and Ammy's copies.
- The low finding that the review of 27 Nov 2026 left open is fixed. The library was filtered and sorted twice on every update of the grid, and now it is once.
- A cancelled lookup throws `CancellationError`, as in Issun, so a cancelled pass over the albums waiting for their details stops at once.
- `AppleMusicLink.first(in:)`, which nothing called, is gone. The grid's 600 px cover size is one constant, and the long-press card uses it too.
- Each hard-coded number's comment says where it was measured or that it's an estimate, from the look check's list.
- `publish-source.yml` passes Albums' config to kaydenpmd/apps' `build_source.py` with `--app-config`, in place of an inline script that merged the two.

**What people see and hear.** The check didn't change any files. It proposed 22 changes, and the notes check a subtitle for the listing, "Save albums for later", which wait for the owner's yes. The notes have no record of the owner approving Albums' wording. Claude wrote it between 24 Oct and 2 Nov 2026, and "OK all six" on 28 Nov 2026 covered behaviour only. A way to read the log off the phone was proposed too, the Files app's two keys with the log copied into Documents when the app goes to the background.

## 7 Dec 2026: the owner's answers to the recheck, and build 33

The owner answered the recheck's proposals on 7 Dec 2026, in the session that made them. Each change had a code, B1 to B25 for Albums. The owner's words, which answer for Ammy and the site too:

> a17: too technical for a description imo. the only things i want to really advertise the app on are its versatility in where to send music. and don't even try to make that sound cooler than it is. don't mansplain the superfluous stuff like the history page. that's a given. nobody cares / b19: don't name just sidestore. altstore and other sideloading methods exist too. in fact most people are probably using altstore currently / otherwise i think i like all your ideas. now for the questions: / q1: keep the notifications / q2: keep / q3: release

What changed, by code:

- B1. Covers have a hairline in the system's separator colour, one device pixel wide, drawn only on a cover that has loaded.
- B2. A cover that isn't square fits inside its square, centred.
- B3. The share sheet's cover has no shadow.
- B4. The share result has no bounce or zoom. It fades in.
- B5. The share sheet closes with Apple's close button, where Done was.
- B6. VoiceOver calls the link field "Link".
- B7. The error under the link field and the reason in the share sheet can be selected and copied.
- B8. VoiceOver reads the reason after the status.
- B9. Every string people see has curly apostrophes.
- B10. The delete question's message is "“Title” stays in Apple Music."
- B11. The empty library says "In Apple Music, tap Share on an album, and then tap Albums. To paste a link instead, tap Add Album."
- B12. The paste directions end "In Apple Music, tap Share, and then tap Copy."
- B13. A typed link that isn't Apple Music's gets "Enter a link to an album or song in Apple Music."
- B14. A clipboard with no Apple Music link gets "Copy a link to an album or song in Apple Music, and then tap Paste."
- B15. A link to the library gets "That’s a link to your Apple Music library. Share the album from its Apple Music page instead."
- B16. The share sheet says "Added to Albums" and "Couldn’t Add to Albums", and "You can add only albums and songs."
- B17. The share sheet says "Albums couldn’t reach Apple Music. The album’s details appear the next time you open Albums."
- B18 and B19. The notice in the app says "This copy of Albums has no App Group, so it can’t add albums you share from Apple Music. Reinstall Albums with an app that supports App Groups, such as AltStore or SideStore. Pasted links still work." The share sheet says "This copy of Albums has no App Group, so it can’t add what you share. Reinstall Albums with an app that supports App Groups, such as AltStore or SideStore." The proposals said "Reinstall Albums with SideStore", which the owner corrected. The design library's interface-text rulebook has the correction under "Mistakes found", and a rule from it, "Ways to install".
- B20. The share sheet says "Share an album or song from Apple Music."
- B21. No version of the icon has a drawn shadow, and the dark icon's background is transparent. kaydenpmd/apps' `public/albums-icon.png` is the new light icon, listed as `?v=2` (kaydenpmd/apps `cadaedd`).
- B22. The listing's colour is `#0088FF`, as Ammy's and the source's are.
- B23. The listing's subtitle is "Save albums for later".
- B24. The About box on GitHub has the description "Keeps a list of Apple Music albums to listen to later." and the website https://apps.kaydenpmd.net/app/albums.
- B25. The app copies `albums.log` and `albums.log.old` into Documents each time it goes to the background, and the Files app shows them.
- Q2. Ammy's README stays, so Albums has one in the same form, which names AltStore and SideStore both.
- Q3. Merge `a1207f5` took `recheck-2026-12-06` into main, and build 33 went out as v1.0-b33.

The icons need a look on the phone, because Apple doesn't document all of what iOS does with them.
