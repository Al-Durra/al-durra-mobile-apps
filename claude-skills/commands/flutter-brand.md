---
name: flutter-brand
description: Turn the client's brand files into exact theme tokens (BRAND.md, ColorManager, AppColors, AppText, AppSize, AppTheme, fonts, contrast and token tests).
argument-hint: "[brand files folder]"
disable-model-invocation: true
---

# /flutter-brand: Phase 2

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 2 and Part 12 §14.5–§14.6**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Read every brand source given, build docs/BRAND.md, then the theme files and tests. Exact values only.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
