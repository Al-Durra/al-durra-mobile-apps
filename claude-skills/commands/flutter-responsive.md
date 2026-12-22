---
name: flutter-responsive
description: Make the app work on phones and tablets in portrait and landscape: breakpoints, adaptive shell, capped columns, landscape-phone rules, gallery at 7 sizes.
argument-hint: "[screens or feature]"
disable-model-invocation: true
---

# /flutter-responsive: Phase 6

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 6**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Add Breakpoints/ResponsiveContext/AppShell, fix every screen in scope (whole app if none), render the gallery at the 7 sizes and fix overflows.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
