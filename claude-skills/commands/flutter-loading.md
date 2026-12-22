---
name: flutter-loading
description: Apply the loading technique: skeleton screens, button spinners, brand loader overlay, empty vs failed states, action locking.
argument-hint: "[screens or feature]"
disable-model-invocation: true
---

# /flutter-loading: Phase 5

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 5 and Part 12 §14.2, §14.8–§14.10**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Find every loading/empty/error path in the given scope (whole app if none) and bring it to the rules.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
