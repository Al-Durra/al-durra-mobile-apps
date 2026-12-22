---
name: flutter-feature
description: Build one feature/screen the standard way: model → repository interface + impl → cubit → screen, translations, skeleton, responsive, tests.
argument-hint: "<feature name> [spec or journey reference]"
disable-model-invocation: true
---

# /flutter-feature: Phase 10 for one feature

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 12 §17 checklist, Parts 2, 4, 5, 6**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Build the feature end to end following the §17 checklist and the brand/loading/responsive parts.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
