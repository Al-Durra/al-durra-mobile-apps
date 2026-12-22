# Done checklist: before handover or release

Run it top to bottom. Report any item that is skipped, and say why.

## Gate

- [ ] `bash tool/check.sh` is green: format, l10n key parity, `flutter analyze` with 0 issues, all tests.
- [ ] Gallery rendered (`UI_GALLERY_OUT=… flutter test test/gallery_test.dart`) at the responsive.md §5 sizes, in every language and both themes. PNGs reviewed, no overflow.
- [ ] Release build launched on a real device or emulator (Android) and a simulator (iOS). Cold start, sign-in and the main journey all work.

## Brand

- [ ] Every token matches `docs/BRAND.md`, and the token test passes. Derived tokens are marked.
- [ ] Logo, icon and native splash come from the client vector. The splash's last frame = the native splash = the app bar mark.
- [ ] Fonts as specified (or the documented substitute), Arabic included.
- [ ] Screens compared with the Figma/journey frames. Differences are listed in *Conflicts*.

## Motion and loading

- [ ] Splash ≤ 2.3 s. Cold start only. Bootstrap runs in parallel. Reduced motion shows the end state at once.
- [ ] Skeletons on every loading screen; button spinners on every request button; brand loader only for full-screen waits; brand pull-to-refresh on lists.
- [ ] Empty versus failed are distinct, and Retry works.
- [ ] No `Future.delayed`, no idle loops, and `pumpAndSettle` doesn't hang.

## Responsive and accessibility

- [ ] Phone and tablet, portrait and landscape: no overflow, nothing unreachable, state survives rotation.
- [ ] Text scale 1.3, RTL, dark mode, 44 dp targets, contrast ≥ 4.5:1, semantics labels on icon buttons.

## Platform

- [ ] IDs, display names per language, icons and splash are correct on both platforms.
- [ ] Permissions = the brief's list, each with a localised rationale, requested in context.
- [ ] Android: `allowBackup=false` plus data extraction rules, cleartext in debug only, signing from `key.properties`, `localeConfig`.
- [ ] iOS: scene manifest, `CFBundleLocalizations`, privacy manifest, `ITSAppUsesNonExemptEncryption`, capabilities.
- [ ] Maps and Firebase keys come from git-ignored files or CI secrets, and are restricted.

## Security and performance

- [ ] security.md §9 checklist done.
- [ ] performance.md checklist done (profile mode on a mid-range Android).

## Delivery

- [ ] CI green on `main`. Dev build published (or the reason it isn't, e.g. no signing secrets).
- [ ] `docs/PROJECT-BRIEF.md` updated: *Waiting for* reflects reality, and decisions are logged.
- [ ] README: how to run (FVM, env file), how to build, where the secrets live (not their values), and how testers install.
