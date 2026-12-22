---
name: flutter-new
description: Build a NEW Flutter app end to end: kickoff questions once, then every phase (setup, brand, core, splash/motion, loading, responsive, platform, security, performance, CI/CD, features, done gate).
argument-hint: "[client files folder] [notes]"
disable-model-invocation: true
---

# /flutter-new: Phases 0–11 (the whole build)

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Parts 1–12 as each phase needs them**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Run the full build described in SKILL.md: Phase 0 questions once, then Phases 1–11 without stopping.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
