---
name: flutter-check
description: Run the done gate: check.sh, gallery, release build launch, done checklist + security and performance checklists, then report.
argument-hint: "[notes]"
disable-model-invocation: true
---

# /flutter-check: Phase 11

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 11, Part 8 §9, Part 9 checklist**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Run every gate item, fix what fails, report each item as pass / fixed / skipped (with reason).
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
