---
name: flutter-splash
description: Add the logo-as-code, animated logo splash, native splash, brand loader, pull-to-refresh, motion system and icons generated from the client's SVG.
argument-hint: "[path to logo SVG] [tagline]"
disable-model-invocation: true
---

# /flutter-splash: Phase 4

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 4**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Build BrandGeometry from the SVG, the painter, splash + gate, AppMotion/Haptics/Reveal, BrandLoader, BrandRefresh, render icon/splash PNGs, run flutter_launcher_icons and flutter_native_splash, add the tests.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
