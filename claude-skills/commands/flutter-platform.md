---
name: flutter-platform
description: Configure Android and iOS: IDs, names per language, permissions, signing, backup rules, cleartext debug-only, scene manifest, privacy manifest, Firebase, maps keys.
argument-hint: "[what to add, e.g. maps, firebase, camera]"
disable-model-invocation: true
---

# /flutter-platform: Phase 7

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 7**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Bring android/ and ios/ to Part 7. Keys go in git-ignored files or CI secrets only; ask for any key that is needed and missing.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
