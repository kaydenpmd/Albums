# Context for Claude Code

Albums keeps a list of Apple Music albums to listen to later, in a grid styled like the Albums page of the Music app's Library. A share extension saves albums from the share sheet. The app's bundle ID is `com.local.albums`, the extension's is `com.local.albums.ShareExtension`, and the App Group is `group.com.local.albums`.

The owner's ask (24 Oct 2026): "I basically just want it to just be a fancy list of album links but it looks like it came out of the apple music app. Like one of its two-column library pages", and "my main idea for a use case is saving things to listen to later".

The owner works on Windows with no Mac. As in Ammy (`C:\Users\links\Repos\Ammy`), the project is an XcodeGen `project.yml`, CI on a `macos-26` runner builds it, and AltStore, SideStore or another way to sideload installs the `.ipa`. Text that tells people how to install Albums names AltStore too, and never SideStore alone, as the owner asked on 7 Dec 2026: "altstore and other sideloading methods exist too. in fact most people are probably using altstore currently". The owner installs with SideStore. The PC can't build the app, so CI is the first to compile each change.

## Decisions

**Exact lookups only.** Album details come from iTunes Lookup by catalog ID (`Shared/AlbumMetadataService.swift`), the same lookup Ammy and Issun use for cover art. Albums never searches by name or guesses from a page's text, so either the ID resolves or it doesn't. The lookup tries countries in this order: the link's storefront, the device's region, then none. The owner: "i have a good itunes lookup solution with ammy/issun. copy it over if you can find it. should involve no fuzzy search".

**No accent colour.** Albums uses the system's default tint, because iOS 27.2 made the Music app black and white, with the system blue for highlights. Albums' icon is black on white, and white on black in dark mode. The icon is a grid of four tiles with 60% corner smoothing, the iOS squircle, and `scripts/make_icon.py` draws it. These are the owner's choices of 24 Oct 2026. Since 7 Dec 2026 no version of the icon has a drawn shadow, and the dark version's background is transparent, so iOS draws its own, as Apple's icon guidance asks (design library, `apple/ios-app-icons/NOTES.md`). kaydenpmd/apps' `public/albums-icon.png` is a copy of `AppIcon.png`, listed as `albums-icon.png?v=2`. Copy it there again whenever the icon changes, and bump `?v=` in `source.config.json`, because SideStore caches the icon by its address.

**Covers are links.** Tapping a cover opens the album in Music, and a long-press shows Copy Link, Share and Delete. Playback stays in Music. Albums had an album page until the owner had it removed on 27 Oct 2026: "remove the album page i just want album covers to be links to the albums".

**One list.** On 2 Nov 2026 the owner had the listened marks and their filter removed: "remove the mark as listened feature. just the main list". Libraries saved before then may still have a `listenedAt` on each album. Reading ignores it, and the next write drops it.

**The long-press menu has Music's design and Albums' own actions.** The menu has a card with the cover, title, artist and a chevron on top, then a row of two (Copy Link, Share), then Delete from Library on its own. Its only actions are the ones that manage the Albums library, the owner's rule of 1 Nov 2026. Play, Shuffle and Play Next stay out, because a tap already opens the album in Music, where Play is one more tap. Tapping the card opens the album, as Music's card does. That needs UIKit's context menu (`willPerformPreviewActionForMenuWith`), because SwiftUI's `.contextMenu` shows the same card but can't act on a tap on it. So each grid cell is `AlbumGridItem`, a UIKit view controller that hosts the SwiftUI cell.

**The layout copies measurements of Music.** The grid's numbers were measured from screenshots of Music in iOS 26 and 27.2 on a 402 pt iPhone, and they're in `LibraryView`'s doc comment. The research is in the design library, `C:\Users\links\iCloudDrive\design-research\apple\ios-music-library-albums\`, with the owner's iOS 27.2 screenshot of the long-press menu and the mistakes the owner caught. Read its `NOTES.md` before changing how Albums looks.

**Albums never alters album artwork.** It shows each cover whole, in a square, with no fading, cropping or blending. The owner turned down a faded, edge-to-edge cover on 25 Oct 2026: "i hate this btw please just show it in a square like normal". Since 7 Dec 2026 a cover that isn't square fits inside the square, centred, with nothing behind it, and every cover has a hairline in the system's separator colour, one device pixel wide, as Ammy's has. The grey placeholder has none.

## Publishing

Albums is listed in Kayden's Source (apps.kaydenpmd.net) next to Ammy. Since 6 Dec 2026 that source is `public/source.json` in the private kaydenpmd/apps repository, which Cloudflare Pages serves. That repository's `CLAUDE.md` describes the source.

Pushing to `main` is releasing, and the commit message is What's New. A push that changes only `**.md`, `scripts/**` or `source.config.json` doesn't release (`paths-ignore` in `publish-source.yml`), so a change to `source.config.json` goes live with the next release. A run of `publish-source.yml` by hand publishes it sooner, with a new build.

Every other push to `main` runs `publish-source.yml`. It builds the app with `build-ipa.yml` and makes a GitHub Release here that hosts the `.ipa`. Then it checks out kaydenpmd/apps and runs that repository's `scripts/build_source.py`, with its source-wide settings and this repository's `source.config.json` app block. Publishing runs one at a time (`concurrency` in `publish-source.yml`) and only from `main`.

README.md says what Albums is and how to install it, in the form of Ammy's, which the owner kept on 7 Dec 2026. Since 5 Dec 2026 the README and the listing's subtitle and description are Claude's to write, and they go out without the owner checking the wording (global CLAUDE.md, "Public-facing text"). The subtitle is "Save albums for later", and the description is empty. The listing's colour is iOS 26's system blue, `#0088FF`, as Ammy's and the source's are. `source.config.json` keeps `"localizedDescription": ""` rather than dropping the key, because the source's `build_source.py` keeps the published text when the key is missing. Commit messages become What's New, so write them as release notes.

The push into kaydenpmd/apps uses the `SOURCE_DEPLOY_KEY` secret, an SSH deploy key that can write to that repository only. This repository is public because the `.ipa` has to download without a login, the same reason Ammy's is.

`source.config.json`'s `appPermissions.entitlements` must list every entitlement in the app and its extension, so an entitlement added in `project.yml` goes in the list too. AltStore refuses to install an app with an entitlement the source didn't declare ("undeclared permissions"). SideStore runs the same check (`VerifyAppOperation`) only for sources with `"version": 2` or higher, and Kayden's Source has no `version` key, so SideStore skips it today. Don't read a SideStore install failure as a missing entitlement for that reason.

**The share extension and the free tier.** On current iOS, app extensions count toward a free Apple ID's three active apps (SideStore's `activeAppLimitIncludesExtensions`), so SideStore offers to strip Albums' extension at install. Stripping it removes the share sheet entry. The option to pick is "Keep App Extensions (Use Main Profile)", which signs the extension with the app's own profile, so it takes no extra slot next to SideStore and Ammy. The owner installed Albums that way. "Register App ID for Each Extension" is the fallback if that option stops working, at the cost of a slot.

## The App Group under SideStore

1. **The entitlement has to be in the binary.** SideStore grants only the entitlements it finds in the app's code signature. CI builds with signing off, so `build-ipa.yml` ad-hoc signs (`codesign --sign -`) the extension and then the app with the `.entitlements` files that XcodeGen generates, and fails the run if the group is missing. Without that step, the share extension and the app each get a private library, and albums shared from Music never reach the app.
2. **SideStore renames the group** to `group.com.local.albums.<TEAMID>`, and the app to `com.local.albums.<TEAMID>`. Nothing in Info.plist names the renamed group. `Shared/AppGroup.swift` reads the group from the executable's own code signature, the way SideStore finds its own group, and falls back to names worked out from the bundle ID.
3. **If no group works,** the app shows a notice instead of failing quietly, and the share extension refuses to save.

## Storage

`Library.json` in the App Group container holds the library, and both processes write it. A change to the library reads the file, changes it and writes it back under `NSFileCoordinator`, so neither process overwrites the other's albums. The app reloads the file when it becomes active. An unreadable file is moved aside as `Library-unreadable-<time>.json` and never overwritten. A change that can't be written leaves the library in memory as it was, and `LibraryFile` logs the error. Add Album and the share sheet then show the system's description of the error. A failed delete leaves the album in the grid with no message, the owner's choice of 28 Nov 2026. Artwork is cached as `Artwork/<id>-<pixels>.jpg` in the same container, at 700 px for the share sheet's 220 pt card on a 3× screen, so covers the extension fetched show in the app at once.

## The log file

The app and the share extension write everything they do to `albums.log` in the App Group container (`Shared/LogFile.swift`), and past 5 MB it moves to `albums.log.old`. After its time stamp, each line names the process that wrote it, and a tag such as `[screen]`, `[share]`, `[library]` or `[lookup]` names the part. Each line also goes to the system log. **A new thing the app or the extension does gets a line.**

Each time the app goes to the background, it copies `albums.log` and `albums.log.old` into its Documents folder (`LogFile.copyToDocuments`). The Files app shows them in an Albums folder under On My iPhone, because Info.plist has `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace`, as Tuner's does. The copy is as new as the last time Albums went to the background.

`LogFile.swift` is a copy of Tuner's, with what two processes sharing one file need, and Ammy has another copy. A fix to one goes to all three.

## Status on 7 Dec 2026

The latest release is build 33 (1.0) of 7 Dec 2026, "Covers that fit, and Apple's wording", with the recheck's changes and the ones the owner said yes to (HISTORY.md, 7 Dec 2026). It compiled in CI with no Swift errors or warnings, and Kayden's Source offers it.

On 11 Nov 2026 the owner had build 6 installed and said "it's working as intended so far". Saving from Music's share sheet worked too, so the share extension and the App Group did, with "Keep App Extensions (Use Main Profile)". The owner didn't report on these one by one, so they're still unconfirmed:
- The long-press menu (build 5 onward):
  - A long-press, then lifting, shouldn't open Music.
  - A scroll that starts on a cover should only scroll.
  - Tapping the card should open the album.
  - Delete should still ask first.
  - The card's dark colour should match Music's. #1C1C1D was sampled from Music, and the system colour is #1C1C1E, or #2C2C2E if the menu draws it elevated.
  - The row of two (Copy Link, Share) should look right.
- Build 19's fixes:
  - A save that fails should say why.
  - VoiceOver should announce a failed add and the result of a share.
  - With VoiceOver on, the share sheet should wait for its close button.
  - Cancel during a paste shouldn't add the album.
- Build 33's changes, once it's installed:
  - The icon on the Home Screen in light, dark and tinted, and in AltStore or SideStore.
  - Covers that aren't square, and the hairline round each cover.
  - The share sheet's close button, and VoiceOver reading the reason after the status.
  - Copying an error by touching and holding it.
  - `albums.log` in the Files app.

## Open

- A look audit of the app's own screens is chosen and not started. On 28 Nov 2026 the owner chose a CI simulator run that captures the screens of Albums and Ammy, to measure them against Apple's apps. The plan is in `C:\Users\links\Repos\Kayden's PC\HISTORY.md`, 2 Dec 2026.

## Checked against

The global CLAUDE.md's "Rechecks against new rules" lists the rules. Each line gives the rule's version, the date Albums was checked against it, and what was left, with the reason. HISTORY.md, "6 Dec 2026: the recheck against the current rules", says what each check found, and its entry of 7 Dec 2026 what the owner said yes to. Build 33 of 7 Dec 2026 has the recheck's changes and the ones the owner said yes to.

- Writing rules for everything Claude writes, 26 Nov 2026: checked 6 Dec 2026, in the notes, the listing, the three latest release notes, and the code comments and log lines written since the sweep of 27 Nov 2026. Left: HISTORY.md's entries, the commit messages and the published releases stay as written.
- One line per paragraph, 18 Nov 2026: checked 6 Dec 2026, in the notes, the release notes, and the strings in `project.yml` and the JSON files. Every paragraph and string was already one line.
- The `commit-msg` hook with vale-ai-tells, 26 Nov 2026: checked 6 Dec 2026. The hook in `.git/hooks` is the same file as Tuner's, and it stopped a test message with tells.
- Public-facing text is Claude's to write, 5 Dec 2026: checked 6 Dec 2026. The release notes meet the rules. After the owner's yes of 7 Dec 2026, the README says what Albums is and how to install it, the listing has a subtitle, and the GitHub About box has a description and a website, as Ammy's do. Left: Issun's About box waits for a session in Issun.
- Interface text, and the rulebook it points to, 7 Dec 2026: checked 6 Dec 2026, in every string people see or hear in `Albums/`, `Shared/`, `ShareExtension/` and `project.yml`. The owner said yes to the changes on 7 Dec 2026, with one correction. B19 had named SideStore alone, and the rulebook gained a rule from it, "Ways to install". Checked again on 7 Dec 2026 against that rule. Left: Music's own text on iOS 27.2, such as the sort labels and the delete question, needs a look at Music on the owner's phone.
- Code gets a check too, 26 Nov 2026: checked 6 Dec 2026. /simplify's four angles went over the code changed since 26 Nov 2026 and the recheck's own changes.
- The review skills, 26 Nov 2026: checked 6 Dec 2026, with SwiftUI Pro and Swift Concurrency Pro over `Albums/`, `Shared/` and `ShareExtension/`. The low finding that the review of 27 Nov 2026 left open is fixed, and the five visible findings went out in build 33 after the owner's yes. Left: the findings that the 27 Nov review rejected stay rejected, for its reasons.
- A project's CLAUDE.md is the present; HISTORY.md is the past, 15 Nov 2026: checked 6 Dec 2026. CLAUDE.md's history moved to HISTORY.md.
- Log everything during development, 15 Nov 2026: checked 6 Dec 2026. The app and the share extension write everything they do to `albums.log` in the App Group container, through a copy of Tuner's `LogFile.swift`, and the Files app shows a copy of it.
- Keep every project level, 26 Nov 2026: checked 6 Dec 2026, against Ammy, Issun and Tuner's iPhone app. Albums took Issun's handling of a cancelled lookup and Tuner's log file, and Ammy and Tuner took Albums' fixes. After the owner's yes of 7 Dec 2026, Albums took Ammy's hairline and fitted covers, and Tuner's close button.
- Follow existing design standards, 28 Nov 2026: partly checked 6 Dec 2026, in the covers' line and cropping, the share card's shadow and motion, and the icon. The changes to them went out in build 33 after the owner's yes, and the icon's wait for a look on the phone. Left: the look audit of the screens and a look at Music on the owner's phone.
- Flags instead of values, 24 Sept 2026: checked 6 Dec 2026. Text styles, system colours and image scales are flags, and each hard-coded number's comment says where it was measured or that it's an estimate. Left: whether Music's 20 pt margin is a system margin, for the look audit.
- Artifacts look like iOS pages, 26 Nov 2026: doesn't apply. Albums has no artifacts.
