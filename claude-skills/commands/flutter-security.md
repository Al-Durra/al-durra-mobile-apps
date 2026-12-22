---
name: flutter-security
description: Run the security pass: secrets, tokens, network, data at rest, deep links/QR/WebView, hardening, privacy, release checklist.
argument-hint: "[scope]"
disable-model-invocation: true
---

# /flutter-security: Phase 8 (security)

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 8**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Check the project against every section of Part 8, fix what fails, then run the §9 release checklist and report each item.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
