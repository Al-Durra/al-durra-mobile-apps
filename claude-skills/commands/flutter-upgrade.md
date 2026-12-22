---
name: flutter-upgrade
description: Upgrade the CURRENT Flutter project to the standard: audit every area, write docs/UPGRADE-PLAN.md, ask once for what is missing, then fix every gap.
argument-hint: "[brand files folder] [notes]"
disable-model-invocation: true
---

# /flutter-upgrade: Existing project mode

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Parts 1–12 as each gap needs them**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Follow 'Existing project mode' in SKILL.md: audit → docs/UPGRADE-PLAN.md → ask once → fix every gap phase by phase → Phase 11 gate.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
