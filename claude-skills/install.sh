#!/usr/bin/env bash
# Installs the flutter-new-app skill and its /flutter-* commands for Claude Code on this machine.
# Usage: bash claude-skills/install.sh   (then restart Claude Code)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
dest="$HOME/.claude/skills"

mkdir -p "$dest/flutter-new-app"
cp "$here/SKILL.md" "$here/techs.md" "$dest/flutter-new-app/"

for cmd in "$here"/commands/*.md; do
  name="$(basename "$cmd" .md)"
  mkdir -p "$dest/$name"
  cp "$cmd" "$dest/$name/SKILL.md"
done

echo "Installed flutter-new-app and: $(cd "$here/commands" && ls *.md | sed 's/\.md$//' | sed 's/^/\//' | tr '\n' ' ')"
echo "Restart Claude Code, then type / to see them."
