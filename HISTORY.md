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

## Dec 17, 2026: the date for a version, Xcode 27 and the listing's pictures

On Dec 17, 2026, the owner asked for every app's version to be the date of its commit with a dev label: "change all my versioning to yyyy.mm.dd with a dev label on all my apps. no build number, at least not right there in the version number", and later that day, "take the build number OUT". `build-ipa.yml` now makes Albums' version from the commit's date and the label in `project.yml`, such as 2026.12.17-dev, and the bundle version is the date alone. The release's tag and the IPA's name carry the short commit, as in `v2026.12.17-dev-a1b2c3d`. So does the log's first line, from Info.plist's `GitCommit`, which `project.yml` fills from the `GIT_COMMIT` build setting, `local` outside CI. `publish-source.yml` no longer passes a build number to `build_source.py`. Builds before this one read `1.0 (<build number>)`, the last of them build 33.

The same day the owner asked for Xcode 27 for Ammy ("can we use xcode 27?"), so that iPhone Duo shows the app on its whole display, and Albums took it too. `build-ipa.yml` runs on the `xcode-27` runner and picks that runner's newest Xcode 27 release with `.github/select-xcode.sh`, a copy of Ammy's, which never picks a beta or a release candidate.

The owner also asked for pictures of Albums on its page on the site, "with albums that i listen to". The albums are the 42 whose songs played most in Issun's log on the PC, ranked by plays. iTunes Search found each one's catalog ID and leaves explicit editions out, so iTunes Lookup then swapped in the explicit edition wherever the catalog has a clean and an explicit one, 8 of the 42. The scripts are in `local/listing-albums/`, which isn't committed. `listing-pictures.yml` takes one picture for each App Store screenshot class with a device on iOS 26 or iPadOS 26, as Ammy's does, and `pictures/` holds its test, a copy of Ammy's without the receiver. iPhone Duo isn't among them, because simctl has no command that unfolds it (Ammy's run 50004899878).

`DemoLibrary.swift` shows the albums. Started with `-demoAlbumIDs`, Albums reads a library file of its own in the temporary folder, with each album waiting for its details, and looks them up as it does an album saved offline. The library screen leaves out its notice about a missing App Group, because CI's simulator build has no signature. Each grid cell's accessibility identifier says whether its album waits for details, has them, or shows its cover, and the test takes its picture once every cell on screen shows its cover.

/simplify's four angles, SwiftUI Pro and Swift Concurrency Pro went over the change before it was committed. Fixed from what they found:
- An ID that isn't a number made a cell that waited for good, because `AppleMusicLink` reads such an address as a link of a kind it doesn't support instead of failing. `DemoLibrary` checks the link's target too, and logs the ID.
- The grid gave every cell a closure for the cover state. SwiftUI can't compare closures, so every phone ran each cell's body again on each keystroke in search. The closure is passed only for the pictures.
- The test read a waiting album from its "Fetching Details" text, which a recheck of the interface text may reword. It reads the identifier "album waiting" instead.
- `AlbumsApp` worked out for itself whether the demo was on. `DemoLibrary.makeFile()` does that, and returns nil without the argument.
- The test's FileHandle calls were soft-deprecated ones that raise exceptions Swift can't catch. They're the throwing calls now, in Ammy's copy too.
- A comment in `publish-source.yml` repeated `build-ipa.yml`'s.

Left, with the reasons:
- Signing the simulator build ad hoc, so that the simulator has the App Group and the screen needs no exception for the pictures. It changes the build Appetize gets too, and no run has shown that the simulator then makes the group.
- Booting the simulator while the test builds, and a build without the IPA for the pictures. Each saves a minute or two of a rare run, and each changes Ammy's copy and its release workflow too.
- `${BASH_REMATCH[1]}` in place of `${VALUE#0.0.0}` in the version step. Ammy's step is the same, and changing it would release Ammy for nothing people see.

The recheck against the rules that changed after Dec 6, 2026:
- American dates, Dec 7, 2026. `convert_dates.py --write` from Kayden's PC changed 54 dates in CLAUDE.md, and the comment in `publish-source.yml` that this change rewrote reads "Dec 6, 2026". The quoted heading "6 Dec 2026: the recheck against the current rules" stays, so it can still be found. Left: `build-ipa.yml`'s "18 Sept 2026" and `AlbumGridItem.swift`'s "1 Nov 2026", in comments beside code this change didn't touch.
- American spelling, Dec 11, 2026. CLAUDE.md's "colour", "centred", "grey" and "cancelled" changed, and so did the "cancelled" of two log lines, in `AlbumMetadataService.swift` and `AlbumStore.swift`, and the comments beside this change in `project.yml` and `ArtworkView.swift`. Left: the comments beside code this change didn't touch, in `AddAlbumView.swift`, `AlbumMetadataService.swift`, `AlbumStore.swift`, `ShareModel.swift`, `ShareView.swift` and `ShareViewController.swift`.
- Interface text, Dec 16, 2026. The rulebook's section on Google's rules for Android apps and its bullet on the owner's text brought to another platform don't apply to an app on iOS alone, and its mistake about Ammy's footer adds no rule. This change adds no text people see.
- The review skills, Dec 17, 2026. The rule's change adds Microsoft's analyzer for WinUI apps, which doesn't apply. SwiftUI Pro and Swift Concurrency Pro went over this change's Swift, above.
- Follow existing design standards, Dec 16, 2026. Albums is on iOS alone, and its screens use SwiftUI's own navigation and sheets, with UIKit's context menu where SwiftUI's can't act on a tap on the card, each modeled on Music. The look audit is still to come.
- Flags instead of values, Dec 7, 2026. Its hex colors for a web page don't apply.
- App screenshots stay current, Dec 17, 2026. Albums' page had no pictures, and the README and the listing in AltStore and SideStore show none. The pictures this workflow takes are its first.
- Versions are dates, Dec 17, 2026. Done by this change.

**The release candidate.** The release of 2026.12.17-dev (654094b), run 50088318261, was built with Xcode 27.3 (27C47) from `/Applications/Xcode_27.3_Release_Candidate.app`, although `select-xcode.sh` was meant never to choose a release candidate. On the xcode-27 runner, names such as `Xcode_27.3.app` are links to that folder, and the script read only the names. Since then it judges each candidate by the name of the folder it leads to, and logs the folder it chose, in all four copies (Ammy's HISTORY.md, Dec 17, 2026, "The release candidate"). A change to the script releases Albums, so the push that brought it here was marked `[skip ci]`, and Albums' next release is the first built with it.

**The pictures on the site.** Run 50094061286 of `listing-pictures.yml` took the nine pictures on 654094b, the release's commit. In its first attempt GitHub cancelled the jobs for the 10.5-inch and 13-inch iPads, because no Mac runner took them, and `gh run rerun 50094061286 --failed` took both in a second attempt, with the same build. They have been on Albums' page on apps.kaydenpmd.net since that day, as WebP files, which the site's `screenshots.py` now makes of every picture (kaydenpmd/apps' HISTORY.md, Dec 17, 2026, "Albums' pictures, and every picture as WebP").

**AppDrop.** The release went up on AppDrop with version 0.12.0 of its command, at https://appdrop.app/d/af6vdipv85. That link's page read "Install Albums" in Playwright's WebKit as an iPhone 15 shows it, and Albums' page on the site links to it with Install with AppDrop (kaydenpmd/apps' HISTORY.md, Dec 17, 2026, "AppDrop on the apps' pages, and Issun's pictures").

**The search field in the pictures.** `LibraryView` puts its search field in the navigation bar's drawer, `.navigationBarDrawer(displayMode: .automatic)`. The pictures show it under the title only on the 9.7-inch and 10.5-inch iPads, which ran iPadOS 26.5. The 11-inch and 13-inch iPads and all five iPhones ran 27.2, and their library screens opened with no search field, in their accessibility trees too. The look audit is where to compare that with Music.

**Two albums replaced in the pictures.** Later on Dec 17, 2026, the owner asked: "replace olivia rodrigo and christina perri in the preview screenshots". Claude took Olivia Rodrigo's "you seem pretty sad for a girl so in love" (1889992111) and Christina Perri's "songs for rosie" (1594430395) out of `listing-pictures.yml`'s ALBUMS. The ranking, run again with `local/listing-albums/album_ids.py` over the demo songs and Issun's log, put Magdalena Bay's "Imaginal Disk" (1751414757) and "XYZ" by Iglooghost, Kai Whiston and BABii (1477092606) next among the albums not already in the list, so they took the places, and the list still has 42.

**A number for a day's later releases.** The same day, the owner asked for a number when a day has more than one release, and then for the form 2026.12.17.1-dev (global HISTORY.md, Dec 17, 2026). `build-ipa.yml` asks `.github/day-number.sh`, a copy of Ammy's, which counts the release tags of that date and label on origin. A release made again from the same commit keeps its number. The build job hands the release its tag, so the tag's form is written in one place. Each release also puts its build on the AppDrop link the site offers, which the owner said yes to that day. These went out with `[skip ci]`, because nothing in the app changed, so Albums' next release is the first with either.

**Every platform on the site.** The same day, the owner asked that each app's page show pictures of each platform the app runs on (global HISTORY.md, Dec 17, 2026). Albums runs on iPhone and iPad, with `TARGETED_DEVICE_FAMILY` 1,2, and its page shows both, so nothing changed.

**The replaced albums on the site.** Run 50127073887 took the pictures at 04e25b1, whose app is the same as 2026.12.17-dev's, and they went on the site in kaydenpmd/apps 4606211. No picture shows Olivia Rodrigo or Christina Perri, in the pictures or their accessibility trees. Only the four iPads' pictures and the iPhone Pro Max's changed, because the replaced albums sat low in the grid, below what the smaller iPhones show, and those four came out the same as before. GitHub found no runner for the iPad Pro 11-inch job three times ("The job was not acquired by Runner of type hosted even after multiple attempts"), and the fourth attempt took it.

## Dec 17, 2026: no label on AppDrop builds

With no `--label`, AppDrop's command labels a build with the git branch of the folder it runs in (`gitBranch` in version 0.12.0's `lib.mjs`), and AppDrop's page shows the label after the app's name. Ammy's and Nuzzle's links read "Ammy (main)" and "Nuzzle (main)" after their first releases from CI, and the owner asked that day: "how much of this dumb shit in parentheses was added by you". Albums' link has no label, because its only build came from this PC, outside a repository. The release step now runs the command from the runner's temp folder, so Albums' releases send no label either. A link keeps its label when a build comes without one, as Ammy's 2026.12.17.3-dev showed, and no version of the command up to 0.14.0 clears one, so Albums' link has none only because it never had one.

## Dec 22, 2026: the look audit of Albums' screens

The look audit the owner chose on Nov 28, 2026, ran in CI on the branch `look-audit`, which holds the lab and is never merged. Run 50257416426 on Dec 18, 2026, and runs 51218463824 and 51234645647 on Dec 22, 2026, photographed Albums and Apple's apps in iOS 27.2 simulators (24B8117) on an iPhone SE (3rd generation), an iPhone 17e, an iPhone 18 Pro, an iPhone 18 Pro Max and an iPad Air 11-inch (M4), each picture with XCUITest's tree of every element's frame. A simulator has no Music app, so the owner's screenshot of Music's long-press menu, iOS 27.2 on an iPhone SE, Nov 1, 2026, is Music's reference. Albums' code in the lab is the release 2026.12.17-dev's. The notes, pictures, captures and scripts are in the design library at `audits/albums-2026-12-22/`, whose `NOTES.md` has every measurement.

**Four differences, each waiting for the owner's yes.**

- L1, the grid's rows. On the SE each row is 8.5 pt shorter than Music's: Albums puts 5 pt between the cover and the title, nothing between the title and the artist, and 16 pt between rows, and Music's baselines sit 0.5 to 1, 3 to 3.5 and 4 pt lower. The 16 came from a low-resolution picture, as `LibraryView`'s comment says. The fix is 6, 3 and 20 pt, which gives rows 222.5 pt apart on the SE against Music's 223. Footnote's `.leading(.loose)` and `.leading(.tight)` don't change a one-line `Text`, which the lab measured, so the fix is numbers.
- L2, Add Album's bar. Cancel and Add are words in glass capsules. Contacts' New Contact, Calendar's New Event and Reminders' New List have an X and a checkmark, each 36 x 36 pt at x 20 and x 319 on the SE, and the HIG's Toolbars page asks for the standard Close button with its symbol. SwiftUI's `Button(role: .close)` and `Button(role: .confirm)` draw the same two at the same frames, which VoiceOver reads as "Close" and "Done". The share extension shows the same text Cancel while it looks an album up, where Reminders' own share extension has the X, so the fix gives the share extension the X in both phases.
- L3, the empty library. "No Albums Yet" would be "No Albums", as Files' empty Recents says "No Recents" and an empty Reminders list "No Reminders", and as Ammy's History says "No History" since its own audit.
- L4, Add Album on the iPad. With `.presentationDetents([.medium, .large])`, there since the first version with no reason recorded, the sheet opens with the keyboard up at the large height, 580 x 1123 pt from y 32. Contacts' New Contact and Reminders' New List are 580 x 660 pt from y 91.5. With the keyboard up the sheet grows to its large height, which the lab's copy of the sheet showed. Without the detents, the copy is 580 x 660 pt from y 91.5 with the keyboard up, as Apple's are, so the fix is to take the line out. On the iPhone the sheet already rests at full height with the keyboard up, as Contacts' does, and without the detents it would lose only its grabber, as Calendar's and Reminders' sheets have none.

**Matching.** The columns and their 20 and 12 pt, the large title at the system margin, the bar's buttons and their capsule, the search field hidden at rest as in Music, the sort menu beside Files' More menu, the long-press card and menu within 0.5 pt of Music's, the question before Delete beside Photos', the share extension's bar beside Apple's sheets, and Add Album's height on the iPhone.

**Settled for the notes.** Music's 20 pt margin isn't a system margin. UIKit's is 16 pt on the 375, 390 and 402 pt iPhones and 20 pt on the 440 pt iPhone and the iPad, and SwiftUI's `.padding`, `.scenePadding` and `.safeAreaPadding` give 16 pt on each. Music's 20 at 375 and 402 pt is its own, so Albums' 20 stays a measured number. Music's Albums page shows no search field at rest in the owner's screenshot either, which answers the question of Dec 17, 2026.

**Not covered.** Music's own text on iOS 27.2 and whether its search field comes with a pull, which need the owner's phone; Music's grid on an iPad, at larger text sizes and in light; the share extension's progress and album card, because the simulator gave Albums no App Group, even signed ad hoc with its entitlements; the empty library's button and Add Album's message, which no Apple page the lab reached has; landscape, motion and a device.

**The lab.** It's Ammy's lab of Dec 16, 2026, without the receiver. Run 50257416426 lost Share and Add Album on every device, because iOS 27.2 asks before Delete in a popover with no Cancel and the test's tap to close it landed inside it. Commit 5c5e767 taps away from the popover and fixed five smaller misses in Apple's apps. Run 51216541844 was cancelled while it waited for a runner. GitHub dropped the first attempts of run 51218463824 and of run 51234645647's iPad job with "The job was not acquired by Runner of type hosted even after multiple attempts", as it did Ammy's listing pictures run beside them, and the second attempts ran. On the SE the share sheet stayed up after the test's tap outside it in run 51218463824, so run 51234645647 opened Add Album first, in a test of its own, and drew the fixes in the lab's Host app. The Host app's copy of Add Album opened at half height with the keyboard down, though it focuses its field as Albums does, so a difference in the iPhone's height drafted from it was dropped once Albums' own sheet was photographed at full height.

**The recheck.** The interface-text rulebook of Dec 18, 2026, was due. Its new sections on GNOME's and KDE's rules for Linux apps don't apply to an app on iOS alone, and its Microsoft and Google pages, fetched again that day, changed no rule. L2's "Close" and "Done" are SwiftUI's own words, and L3's "No Albums" follows Apple's empty pages and keeps the description and the button the rulebook asks an empty state for.

## Dec 22, 2026: the signing date in the log

The owner asked that day for each of their iPhone apps to write the date its signing expires to its log: "actually add that feature to all my ios apps". `SigningExpiry.swift` reads the ExpirationDate of the app's `embedded.mobileprovision` and writes it in a `[signing]` line when Albums starts and each time it comes back to the front. On a free Apple ID that date is 7 days after the app was signed, and iOS stops opening the app then. A copy that is already running keeps running. Where there's no profile, as in the simulator, the line says so. The file is the same in Ammy, Albums and Nuzzle. It passed a test on Linux, on Ammy's branch `signing-expiry-lab`, against profiles signed as Apple signs them. `/simplify`'s four angles went over the change in all three apps and found nothing to change in Albums' two calls.

The look audit's session, working in Albums on the branch `look-audit`, agreed that this session would push the change.

## Dec 23, 2026: the recheck against the rules of that day

The global CLAUDE.md changed its rules for public-facing text, interface text, keeping projects level and following design standards on Dec 23, 2026. Keeping projects level now covers the screen too, after the owner found differences between their apps: "also you haven't been keeping my apps uniform enough". The design library's `templates/app-parts/NOTES.md` lists the parts Ammy, Albums and Nuzzle share, and three of its differences touch Albums.

- **The explicit E.** On the long-press card the E was at the symbol's medium scale, 15.5 pt tall beside capitals 12 pt tall on the SE, in the look audit's picture `captures/run-51218463824/se/menu-dark.png`. The grid's E is at small scale, as tall as the capitals. On branch `uniform-ios` the card's E has the grid's size, and the lab on branch `uniform-lab` photographs it. Ammy's E is in the title's color, and Albums' stays gray, because Albums copies Music's grid and Ammy copies the Lock Screen's player. The design library has Music's E as translucent on iOS (`apple/ios-lock-screen-now-playing`) and flat gray, about 55% white beside a white title, in Apple Music for Windows' grid (`apple/apple-music-windows-explicit-badge`). Ammy's listing picture of the SE shows that `.imageScale(.small)` reaches a symbol inside `Text`: its E spans the same 24 rows as the capitals.
- **Add Album's field.** Ammy's fields have a label above them, and Albums' has a placeholder alone. Apple's own sheets that make something have a placeholder alone in iOS 27.2: Contacts' New Contact says "First name" and Reminders' New List says "List Name" (the look audit, run 51218463824). Ammy's fields are rows of its main screen that keep a value, as Settings' rows do. So Add Album stays as it is.
- **The warning triangle** differs in all three apps, and the design library has no picture of Apple's own warnings in iOS 27, so it waits for a lab.

Albums' text was checked against the new copying rule, and Albums' README, listing and release notes are its own words.

## Dec 23, 2026: the look audit's fixes, and the card's E

On Dec 23, 2026, the owner said yes to all of the look audit's changes in the Everything session: "first of all, do all the proposed look audit changes". The yes covers L1 to L4 with the fixes the audit's NOTES.md gives, the share extension's Cancel under L2 included, and the smaller E on the long-press card, commit 7791079 on the lab branch uniform-lab. The release puts them on 3a66233, which writes the signing date to the log. The E is a commit of its own, 3bbc693, and the four fixes are the commit after it.

**The changes.** For L1, `AlbumGridCell`'s outer stack puts 6 pt above the title in place of 5 pt of padding, its inner stack puts 3 pt between the title and the artist in place of none, and `LibraryView`'s grid puts 20 pt between rows in place of 16. Each row is 8 pt taller. For L2, Add Album's Cancel and Add are `Button(role: .close)` and `Button(role: .confirm)`, and the share extension's bar has the X of `Button(role: .close)` in both phases. The X calls `ShareModel.closePressed()`, which cancels while the album is looked up and closes the sheet after. For L3, the empty library says "No Albums", and for L4, Add Album has no detents. The log says "Close pressed in Add Album" and "Done pressed in Add Album" for the X and the checkmark, and the share extension writes "Close pressed while the album was looked up" or "Close pressed". The comments the changes touched name the X where they named Cancel, and AddAlbumView.swift's comments have American spelling.

**The checks.** SwiftUI Pro went over the diff and found nothing to change. Of /simplify's four reviewers, the ones for reuse and efficiency found nothing. The ones for simplification and depth both found the share extension's branch on the phase in the view, which called the model's `cancel()` or `done()`. The model's `closePressed()` holds the branch now, next to the phase it reads, and the two methods are gone. The simplification reviewer also found the 6 pt above the title given twice, as the outer stack's spacing of 0 and the inner stack's padding. It's the outer stack's spacing now, which lays out the same. Add Album's note on its size moved from under the sheet's closing brace to the view's doc comment.

Ammy and Nuzzle's iPhone app have none of the four differences. Ammy's one sheet, the QR scanner, closes with the X at the system's own size, and its one Cancel is an alert's, which iOS draws as a word. Nuzzle's iPhone app has no sheet. L1 is about a grid, and their pages are lists. Their empty pages say "No History" and "No Entries".

**The lab.** Run 51475296978 built the release on the lab branch look-release-lab, commit 8eb33f3, and photographed it in iOS 27.2 on the iPhone SE (3rd generation) and the 11-inch iPad Air (M4), in dark. In each of its first four attempts, GitHub didn't give one of the jobs a Mac, and the fifth passed. On the SE, each cell of the grid is 202.5 pt tall in place of 198.5, the second row starts at y 352.5 in place of 344.5 and the third at 575 in place of 559. The title is 6 pt under the cover, and the artist 3 pt under the title. Add Album's X and checkmark are 36 pt square, 20 pt from the screen's sides at y 40, and the sheet has no grabber. On the iPad, Add Album is 580 by 660 pt from y 91.5 with the keyboard up, and its X and checkmark are 14 pt from its sides. The empty library says "No Albums" on both. The audit's NOTES.md in the design library has the before and after pictures.

The lab can't show the share extension's X while it looks an album up. The simulator gives Albums no App Group, and each share there ends in "Couldn't Add to Albums", as the audit found.

## Dec 23, 2026: a log sharing try's line before the background task ends

Nuzzle's log sharing lab, run 51397475943, found that a try's line may be lost when the app leaves the screen. `sendIfDue` ended its background task as soon as `send()` returned, while the line still waited on LogFile's queue, and iOS suspends an app once its last background task ends. Since then, `sendIfDue` waits for `LogFile.waitUntilWritten()`, new in Shared/LogFile.swift, before it ends the task. LogSharing.swift is the same file in Ammy, Albums and Nuzzle, and Nuzzle's HISTORY.md has the lab's details.

## Dec 23, 2026: log sharing's lab

Run 51444940688 tried log sharing on the iPhone SE (3rd generation) and the iPhone 18 Pro, in iOS 27.2 simulators in dark mode. It ran from branch log-sharing-lab-2 at 9a9bec4, which is this branch at 205ccb1 with the fix above and the lab's workflow. Before each of its two tests the lab installed Albums fresh, and the test answered the Log Sharing page, pressed Home and opened Albums' page in the Settings app. The lab pointed Albums at https://127.0.0.1:9 with `-labLogReceiver`, and nothing answers there, so nothing went to logs.kaydenpmd.net. Both tests passed on both phones, and the run's artifacts have the pictures and the logs.

After Share with Developer, the switch Share Log with Developer was on, and Albums logged its try within a second of leaving the screen: "no answer after 9 ms, so 1 KB wait for the next try" on the 18 Pro, and "no answer after 39 ms" on the SE. The lines from before the try were in log-waiting.txt and the later ones in log-outbox.txt. Each file started with Albums' header line, which has the version, the copy's number, the iOS version, the model and the time zone. The rest were `[app]` lines, and none had an album, an artist or a file location. After Don't Share, the switch was off, and Albums didn't try to send or keep an outbox.

The lab's build isn't signed, so Albums had no App Group. It then keeps its log and its outbox in its own Application Support folder, as `AppGroup.containerURL` says, and the copy's number and the last try's time in its own defaults instead of the App Group's. The lab's first run, 51431560280, looked for the log and the outbox only in the App Group's container and copied neither, so 9a9bec4 copies them from the folder Albums used. GitHub dropped ten of the photograph jobs' attempts across the two runs with "The job was not acquired by Runner of type hosted even after multiple attempts", and reruns of the dropped jobs ran.

## Dec 23, 2026: log sharing on b412ed6, and three fixes to the shared file

log-sharing now sits on b412ed6, the look audit's fixes, which went to main at 8:27 PM on Dec 23, 2026. The signing line from main's SigningExpiry.swift goes through `writeUnshared` since 475b3f0, so it stays in Albums' own log and out of the copy shared with the developer. A provisioning profile's name, which the line has, can hold an email address or a person's name.

The third lab, run 51487688625, photographed the Log Sharing page, the library after each answer and Albums' page in the Settings app on an iPhone SE (3rd generation) and an iPhone 18 Pro, in iOS 27.2 simulators in dark mode. It ran from branch log-sharing-lab-3 at 2679061. Its app code is this branch's at 475b3f0, on a3dfeb0, which differs from b412ed6 only in HISTORY.md. The lab's lines in AlbumsApp.swift point Albums at https://127.0.0.1:9 with `-labLogReceiver`, and nothing answers there, so nothing went to logs.kaydenpmd.net. GitHub dropped three of the photograph jobs' attempts with "The job was not acquired by Runner of type hosted even after multiple attempts", and reruns of the dropped jobs ran. A first run, 51479716407, was cancelled before it built.

On the 18 Pro, after Share with Developer, Albums left the screen at 02:51:56 UTC and copied its log to Documents 0.6 s later. It logged "[logs] no answer after 20 ms, so 1 KB wait for the next try" 0.9 s after it left. The outbox then had only the run's first line, and the 250 bytes that wait were in log-waiting.txt. Its Settings page showed the switch on, above Version 2026.12.23-dev. The Don't Share test failed after its picture of the library, because the Settings app never started: "Application 'com.apple.Preferences' does not have a process ID". So the 18 Pro has no picture of the switch off.

On the SE, both tests passed, and the Settings page showed the switch on after Share with Developer and off after Don't Share. After Don't Share, neither phone kept an outbox. After Share with Developer, the SE's last log line is "[app] background", at 02:36:08 UTC. The try's line and the copy to Documents never came. Albums' defaults show it took the try at 02:36:08, so the main thread got past `takeTry`. The test then opened Apps in the Settings app, which took 160 s to settle, and the backgrounded Albums didn't run in that time. The outbox's last change, at 02:38, falls inside that time. The same build tried within a second on the 18 Pro, as both phones did in the second lab, so the runner caused it, not Albums.

LogSharing.swift, the file Ammy and Nuzzle share, got three fixes the same day. The lab's build has none of them, and none changes what Albums shows. Ammy's tests in `tests/log-sharing` checked each one on Linux, and a proof branch with the code from before each fix failed the new checks. The runs below are Ammy's, and Ammy's HISTORY.md has the details.

- **The trim ends.** Before 2dc94d8, it never ended when a file came down to its run's first line and lines that passed the limit together. Runs 51488980992 and 51488986326.
- **A no stops a try that is under way**, as in Nuzzle's Android app, since e039682. Albums reads its switch in the Settings app each time it's back on screen. A no there stops a try only if one is still under way then. Runs 51491918787 and 51491923493.
- **A try doesn't follow a redirect**, as in Nuzzle's apps for Android and Windows, since 6c351fc. The redirect's answer, such as 307, is the try's answer, and the log waits for the next try. Runs 51494574349 and 51494578329.

## Dec 23, 2026: the site's pictures of 2026.12.23-dev

Run 51496262802 of `listing-pictures.yml` took the nine pictures again from b412ed6, the release with the look audit's fixes. Each row of the grid in them is 8 pt taller, and they show the same 42 albums as before. GitHub gave five of the nine jobs no Mac on the run's first attempt, and they ran on its second.

kaydenpmd/apps 7a9243c put them on the site with Nuzzle's new Windows picture. Cloudflare kept the old pictures under six of that push's ten new addresses, because the pictures and their addresses went up in one push, and kaydenpmd/apps c38ea4c gave all ten new addresses. The site puts new pictures up in one push and their addresses in the next since then (kaydenpmd/apps' HISTORY.md, "Dec 23, 2026: ten pictures got new addresses").

## Dec 26, 2026: App Analytics, with the owner's words and the switch's

The owner settled the wording of the page that asks about log sharing, and of its switch, for all three iPhone apps. Ammy's HISTORY.md of that day has the owner's words and how the page was built. Albums has it on the branch `app-analytics`, which is main with the work of `log-sharing` in one commit (9a2e297), and `log-sharing` stays as it was at 7487c5f.

- **The page** says "Help Kayden improve Albums by choosing to share app activity and errors with him. You can change your decision later in Settings." `AppAnalyticsPage.swift` and `BlurStart.swift` are new here, the same files as in Ammy and Nuzzle.
- **The switch** was on Albums' page in the Settings app already. It's "Share App Analytics" now, with a gray line under it, and Version has a group of its own.

**Seen in simulators** with Ammy and Nuzzle, on an iPhone SE, an iPhone 18 Pro and an iPad Air 11-inch with iOS 27.2 (runs 51914681411 and 51924461146 in kaydenpmd/Ammy). The page came first. The switch was on after Share with Kayden, turning it off deleted the outbox, and the page didn't come again. Nothing is released.

## Dec 26, 2026: larger text, more contrast and VoiceOver

The owner asked for an Accessibility section on each app's page on apps.kaydenpmd.net, which may name only what an app does by Apple's own criteria. So Claude tested Ammy, Albums and Nuzzle in iOS 27.2 simulators, on branches of kaydenpmd/Ammy whose names start with `accessibility`.

- **Larger Text.** The grid kept two columns at every size, so titles were cut after a few letters at the largest ones. The share extension's card was taller than its sheet there, and the line that says the album was added was off the screen when the sheet closed by itself.
- **Sufficient Contrast.** With Increase Contrast on, the gray line under a link that didn't work kept its usual gray, the words on Add Album were white on a light blue, 2.2 to 1, and the Paste button had 2.9 to 1 in dark mode. A darker tint didn't help Paste, because iOS lightened it again, so the button takes light mode's colors there (run 51978729151 measured 4.57).
- **VoiceOver**, driven by the test service that Xcode 27 has for it, read every screen, added, found and sorted albums, and opened the menu of one, on an iPhone SE and an iPad (run 51987190842). It read the card's chevron as Forward. It also says a placeholder where the card's title has its E, which isn't fixed yet.
- Dark Interface, Differentiate Without Color Alone and Reduced Motion passed as they were. Voice Control doesn't run in a simulator, so nobody has tested it.

The owner said yes to the release at 1:04 PM. GitHub dropped the first build, which had waited 15 minutes for a Mac, and 2026.12.26-dev (9a20fac) was out at 1:28 PM.

## Dec 26, 2026: Select, and Albums checked against all of Apple's guidelines

The owner asked at 12:20 PM whether Claude had been following Apple's design guidelines, and then why the rule for rechecks didn't have them. Until then Claude had compared the apps with Apple's own and opened only the pages for the part it was changing. So the 72 of Apple's 172 pages that can apply were read against Ammy, Albums and Nuzzle. The design library's `apple/hig/NOTES.md` names the pages, how the check was made and what was left. The owner saw what people would notice as a table of 14 changes, with a question about Select, and said at 1:17 PM: "yes to all 14, and add select to albums".

What changed in Albums, with the table's numbers:

| | Before | Since this release |
|---|---|---|
| 5 | No quick way to empty Add Album's field | iOS's gray X |
| 8 | The question before a delete pointed between two albums | It points at the album |
| 9 | The artist on the card after sharing was blue, like a link | Gray |
| 10 | The message that Apple Music couldn't be reached closed after 2.5 seconds | It stays until it's closed |
| 11 | One album in each row on an iPhone SE with Display Zoom on | Two |
| 12 | On an iPad, search was hidden until a pull down, and no key did anything | Search in the bar, Command-N and Command-F |
| 13 | Titles and artists cut off on the two cards at the largest text sizes | Whole |
| | Albums could be shared and deleted only one at a time | Select, first in the ••• menu |

These went in with them, because few people would notice:

- VoiceOver says Explicit after the title on the card above the menu and on the card after sharing. It said nothing useful for the badge there.
- With Switch Control on, the card after sharing stays until its X, as with VoiceOver.
- At the accessibility text sizes a cover is as wide as the screen, and it was drawn from a picture up to half as wide. It loads as many pixels as its column needs now.
- Touching and holding the line about a link that didn't work copies the whole line, and the page scrolls to it. At the largest text sizes it came up behind the keyboard, with its end cut off.
- The icon's files say that their colors are sRGB, with every pixel unchanged.

**What the lab showed** (iOS 27.2 on an iPhone SE, 3rd generation, an iPhone 18 Pro and an iPad, on the branch `guidelines-lab-albums` of kaydenpmd/Ammy, runs 51999946456, 52008935226 and 52023603838, and shorter ones for the marks and the menus):

- Files and Photos were photographed while they select, 146 pictures, and Select copies Files, because an album is an item with a name under it. The words differ by width. A narrow window says "2 Items" and a wide one "2 Items Selected".
- Command-F did nothing until Search had a `Section` of its own in the Edit menu, one of the 15 ways tried.
- The card above the menu was measured at one text size and drawn at the next smaller one, which cost it its round corners. And a card with a title of two lines pushed the end of the menu off an iPhone SE's screen at the third accessibility size, until the card got at most 3/8 of the window.
- With Increase Contrast on, dark mode's blue under the white check had 1.8 to 1. Light mode's has 4.6.
- Since Dec 7, 2026, the line about a link could be selected, with `.textSelection`. Claude looked at it again because of what Ammy's lab had shown. In the released app Copy took one word, "Music." at the usual text size and "to" at the third accessibility size, where the line also ended in "so…" (run 52043650670). The menu copied all of it at both sizes and at the fifth.

The owner got the pictures at 7:35 PM, Select first and then each change beside the released app.

Then Claude found the fault in the line about a link, and the owner got a picture of that fix at 8:40 PM. The owner answered "ship it all" at 12:35 AM on Dec 27, 2026, and 2026.12.27-dev (3f60d19) had it at 12:39 AM. The site got the four new iPad pictures the same night, from run 52038248654. The five iPhone pictures look the same as before, so they stay.

## Dec 29, 2026: App Analytics, ready to release

The owner said yes to the page in Albums on Dec 26, 2026, and again on Dec 29, 2026. The branch `app-analytics` had 16 commits from Dec 22 to 26, 2026. It moved onto 2026.12.27-dev (7b1d2ad) and was compared with Ammy's page, which has been out since 2026.12.26-dev, at Ammy's fb40f6c. The files that the two apps share, `LogSharing.swift`, `LogMessage.swift`, `AppAnalyticsPage.swift`, `BlurStart.swift`, `ProminentWords.swift` and `SigningExpiry.swift`, are the same in both, byte for byte. The rest differs only where Albums does something else:

- Version has a group of its own on Albums' page in the Settings app, because Albums' screen has no rows.
- The outbox, the copy's number and the last try's time are in the App Group, where the share extension can use them.
- Albums asks iOS for no permission, so its page doesn't wait for a question from iOS, as Ammy's does.
- The menu bar's Add Album and Search wait for the answer. Ammy has no commands there.

SwiftUI Pro and Swift Concurrency Pro went over the whole branch. The first two changes below come from them, and the third from Ammy's page:

- **On an iPad, Command-N opened Add Album over the page**, and Don't Share couldn't be pressed until Add Album closed. Both commands are off until the answer.
- **The log gave the size of each cover and of each lookup's answer in bytes.** Apple's servers give everyone the same file, so its exact size can tell which album it is. The log gives KB.
- With Increase Contrast on in dark mode, the words on Share with Kayden are black, as Ammy's are. They were white on a light blue.

They also found that the share extension's last lines may miss the shared log. `LogFile.flush()` waits for Albums' own log and not for the outbox, and iOS can end the extension soon after. The wait would go in `LogSharing.swift`, which all three apps share, so it wasn't added here. In the lab below, all 12 lines of a share were in the outbox, the last one too.

**What the lab showed** (iOS 27.2, dark mode, run 52608801141 on the branch `albums-lab`, where logs.kaydenpmd.net leads to the Mac itself, so nothing was sent):

- On an iPhone SE (3rd generation), an iPhone 18 Pro and an iPad Air 11-inch, the page is Ammy's to the pixel, except for the app's name and, on the SE, where the lines after the name end.
- After Share with Kayden, a try was due when Albums left the screen, and it ended with "no answer after 232 ms, so 1 KB wait for the next try" on the SE. After Don't Share there was no outbox, and the second start didn't ask.
- For the shared log, a test used a library of 24 albums. It typed a search and a link, deleted an album from its menu and selected two others. Albums' own log named all 24. The shared one had 69 lines with 55 "<private>" in them, and no title, artist, album number, link or typed word.
- With the build from before the fix, Command-N opened Add Album over the page on the iPad. With the fix, both keys did nothing until Don't Share, and both worked after it.
- Run 52618799840 photographed Albums' page in the Settings app on the iPhone 18 Pro and the iPad, where the switch was on after Share with Kayden and went off with a tap. The first run couldn't, because Settings' list of apps stays empty for minutes on a new simulator. It also shared an album through iOS's share sheet, which said "Added to Albums".

**The release and the license.** That evening the Everything session read the diff and the labs' pictures and released the branch as 2026.12.29-dev. Two commits went in under the release's own. One adds GPL-3.0, which the owner chose the same day: "i want gpl-3.0 i think for everything. use kaydenpmd, and then my government name where necessary". Albums has no code or library from anyone but Apple, so nothing stands in the license's way. The other takes Nuzzle's copy of `LogSharing.swift`, which can leave out the time of day. Albums leaves that option off.

## Dec 29, 2026: sideways, and the iPad's pointer, keys and drags

On Dec 29, 2026, the owner said yes to two proposals that the check against Apple's guidelines had left: "Ammy, Albums and Nuzzle turn sideways, as most of Apple's iPhone apps do" and "Albums on an iPad gets the pointer effect, arrow keys and drag and drop". Albums' part was built that night and the next morning, on the branch `sideways-ipad`, from 2026.12.29-dev (afd9484).

**What Apple's apps do.** The iOS 27.2 simulator has 19 of Apple's apps on its Home Screen, and 16 of them allow both sides on an iPhone (run 52803627367). Reminders, Settings and Wallet stay upright. Photos was photographed there. On an iPhone's side it has 5 photos in a row in place of 3, and iOS hides the status bar. The photo in the middle of the screen stays in the middle, and back upright the page is where it was, to the point. While it selects, it keeps the iPhone's layout, on a Pro Max too. Music isn't in the simulator, so its code of iOS 26.1 was read. It draws the keyboard's ring around the cover, drags an album as its link and has no effect under the pointer. So the lift comes from Apple's guidelines on pointing devices. Photos takes every chosen photo along when one of them is dragged.

**Sideways.** The grid already took its columns from the page's width, so a turn gives three albums in a row on an iPhone SE and four on a Pro Max. A Pro Max on its side has the regular width of an iPad's window. Albums went by the width alone, so the search field moved into the bar during a turn, and iOS drew it over the covers. A window now counts as wide only when it's tall too.

**The same albums after a turn.** Left alone, a SwiftUI page keeps its distance from the top, and a turn and back moved a Pro Max up to 5 rows from where it had been. The first fix was still up to 2.5 rows off. So ten ways ran in a small app on an iPhone SE and a Pro Max (run 52702108946). One of them put the album in the middle at every turn, came back to the same point and left the tap on the status bar working. It scrolls to the middle album each time the width changes, and to the old distance from the top at the old width. The ways that held the place until the next scroll stopped the tap on the status bar, because SwiftUI doesn't report that tap as a scroll. The next lab showed that a page 2 points from its top lost its large title after a turn and back, so a page less than half a screen from its top is left alone. iOS brings such a page back to within 30 points by itself.

**The arrow keys and Return.** Eight ways of building the grid ran with UIKit's own focus log (runs 52633423469 and 52677836112). The arrow keys went from album to album when each album's view could take the focus and all of them were in one focus group. Return went past the album until the view could be the first responder too. XCUITest's `typeKey` couldn't show any of it, because it attaches a keyboard for each key alone. Keys sent into the simulator from outside could.

**Drags.** UIKit's drag interaction takes an album out, and SwiftUI's `onDrop` takes a link in. They're on an iPad only, because the proposal was about the iPad. A dropped link comes as data with a property list in it. `URL(dataRepresentation:)` made a wrong link of it without an error, so the first links dragged from another app gave "Couldn't Add to Albums" (run 52687310714). `NSURL` reads it. Sharing to Albums and pasting a link never had this fault, because they don't get that data. Two songs of one album in one drop added the album and then brought up "Couldn't Add to Albums", because the second song found it in the library. A drop now remembers which albums it added (081e5d0). In the simulator the build before that change showed the alert for two songs of one album, and the changed build added the album without one (run 52810039815). An album that was in the library before the drop still brings up the alert (run 52830201588). Two runs before that one say nothing about Albums. In 52814515732 the test held each drag for 35 seconds and the drops were lost, and in 52825615238 GitHub's Mac didn't start the app that the test drags from in time.

**The pictures of a drag.** A film of three chosen albums in the air showed the cover under the finger disappear after about a second (run 52718965019). Until then the app draws the picture that it lifted, and from then on iOS draws the drag itself. Albums gave iOS a cover for the two other albums alone, because iOS keeps the lifted picture of an album without one. A small app tried eleven ways (run 52732100830). When the cover has a menu, as in Albums, its lifted picture disappears as soon as iOS stacks the other covers. Music gives iOS a picture of every album it drags, and with that the whole stack stays. Albums gives one for the cover under the finger too since then.

The next film showed a drag with a number and no picture, after Albums had been in the background (run 52739059140). iOS empties an app's memory of pictures there, and the drag took its covers from it. Now they come from their files. With all 42 albums chosen, the finger had nothing under it for 1.7 seconds in the simulator, because iOS asks for every picture before it shows the first one (run 52766660387). Its stack shows no more than four, so Albums makes four.

**What the last labs showed.** An iPhone SE and a Pro Max ran on 452ae96 (run 52739059140) and an iPad Air 11-inch on e485f24 (run 52775670128), all with iOS 27.2. Between the two builds only the pictures of a drag changed. Upright, 19 of 21 screens on each device were the same to the pixel as in 2026.12.29-dev. The rest differed by the text cursor and, on the iPhones, by the length of the test's own swipe. On a sideways iPad, 14 of 16 were the same. One differed by the text cursor, and in the other iOS put the sort menu 2 points further left, with every other element in its old place. After each turn the page came back to the same point on all three devices. A search kept its text and its results through four turns on both iPhones, with the keyboard up and with it down. The arrow keys, Return, the pointer and links dragged from Safari worked on the iPad in run 52739059140. Drags to and from a second app, with 1, 3 and 42 albums, kept the cover under the finger in run 52775670128.

**Left.** A cover dropped onto a page in Safari isn't tested, because the test took hold of the window's bar. Drags on a sideways iPad aren't tested either, because the simulator loses them there. On an iPhone SE's side, the text of the App Analytics page goes under its buttons until it's scrolled. The card above an album's menu shows an empty cover for a moment after Albums has been in the background, as it did in 2026.12.29-dev. On a Pro Max, a page near its top comes back 30 points further down. CLAUDE.md lists what needs a real iPhone or iPad.

**The release.** The owner said yes at about 12:46 PM on Dec 30, 2026, on the condition that one more drag test passes. It passed on its third run, 52830201588. All four drops arrived, two new albums came in without an alert, and the two that were already in the library each brought up theirs. The Everything session read the diff and released the branch as one commit, 980ab50, and 2026.12.30-dev was in Kayden's Source at 2:33 PM. The file there has the release's size and hash. Its Info.plist lists upright and both sides for an iPhone, and all four directions for an iPad. Nobody has tried it on a real iPhone or iPad yet.

## Dec 30, 2026: no title

On Dec 30, 2026, the owner had Ammy's name taken off its main screen. Apple's Toolbars page says "Don’t title windows with your app name", and that the title area can stay empty where a title isn't needed. Asked about Nuzzle, the owner answered: "take it out. same for albums right now". Apple's own apps, such as Settings, have their names as titles, and the owner knows it: "just wanted it known lol. but i'd rather follow their guidelines than their patterns i guess".

**What changed.** The library's title was "Albums", large. Now it's empty and inline, so the covers start right under the search field, which is right under the bar's buttons. While someone selects albums, the title still says "Select Items" or counts them. The share sheet's title stays "Albums", because it says which app the album goes to.

**App Analytics.** The page has no bar, so on iOS 26 its text ran sharp under the clock, and in an iPad's window the window's buttons could cover its top. Ammy's main screen had both faults once its title was gone, and `UntitledPageTop.swift` fixed them there. Albums has the same file now. In an iPad's window it also blurs what passes behind the window's buttons, on iPadOS 27 in a strip with a line under it, as in Settings. Ammy's HISTORY.md, Dec 30, 2026, has the measurements.

**Seen in simulators**, on branches of kaydenpmd/Ammy that never go to main. The library, Select's title and the App Analytics page were right on an iPhone SE (3rd generation), an iPhone 17 Pro and an iPad Pro 11-inch with iOS 26.5, an iPhone 18 Pro with iOS 27.2 (run 52854094743), an SE with iOS 27.2 (run 52865060586) and an iPad Pro 11-inch with iPadOS 27.2 (run 52870111115). In a small window on the iPad with iPadOS 26.5 and 27.2, the page's buttons are in reach or a scroll away, at the regular text size and at Accessibility L (run 52874221139). An earlier test had seemed to show that the page doesn't scroll there, but its swipes began beside the window.

## Dec 30, 2026: the icon in layers

Ammy's, Albums' and Nuzzle's icons are made of layers now, as Apple prefers. The owner said yes to that on Dec 29, 2026, and wanted to see each one first. They saw them beside the old ones on Dec 30, 2026, and wrote the next day: "ship new icons too". Ammy's HISTORY.md, the same date, has the reasons and the runs.

`Albums/AppIcon.icon` is an Icon Composer document with one SVG for each tile, and the bookmark is cut out of the first one. The drawing is the same. The asset catalog is gone, because the icon was all it had. All four tiles are in one group. In Default and Dark, iOS gives each tile a light edge and a small shadow. On iOS 27.2 the plate was milky in Clear and Tinted. It's clear glass now, and the tiles have sharp edges.

`public/albums-icon.png` on the site didn't change. The script draws the same picture within a quarter of a pixel at the bookmark's edge.

## Dec 31, 2026: the site's pictures, and the search field at rest

Since 3:04 AM, the nine pictures on apps.kaydenpmd.net are of 2026.12.31-dev (379e34c, run 52930137879).

**What they showed.** On the iPads the covers start 52 pt higher than in the pictures before. On the five iPhones with iOS 27.2 they start at the same height, because the search field is where the title was. With the large title, iOS 27.2 hid the field until a pull, as in Music. With no title it shows the field from the start. So the release's note, "the covers start higher", is wrong for those iPhones. The owner had seen the library without its title in a picture of an iPhone SE with iOS 26, and hadn't been told about the search field.
