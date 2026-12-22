---
name: flutter-cicd
description: Create CI/CD: GitHub repo, Actions workflow, signing keys and secrets, dev builds on push, releases on tags, optional TestFlight/Play.
argument-hint: "[owner/repo] [public|private]"
disable-model-invocation: true
---

# /flutter-cicd: Phase 9

Input from the user: $ARGUMENTS

1. Read the rules in `$HOME/.claude/skills/flutter-new-app/SKILL.md` and the parts named here from
   `$HOME/.claude/skills/flutter-new-app/techs.md`: **Part 10**. Run `grep -n "^# Part" techs.md`
   to find the line numbers, then read each part with offset/limit.
2. Ask only for what is missing (owner, visibility, publish targets, keys). Create the workflow from the template, keys outside the repo, secrets with gh, push, watch the run until green.
3. Work without stopping. Ask only for inputs that block the work and have no sensible default, all in one message.
   Missing keys become placeholders, listed under *Waiting for* in `docs/PROJECT-BRIEF.md`.
4. The project's own `CLAUDE.md` rules win. Brand values come from the client's files, exactly.
5. Finish with `bash tool/check.sh` (or `fvm flutter analyze` + `fvm flutter test`), a local commit, and a
   short report: what changed, what was verified, what is waiting.
