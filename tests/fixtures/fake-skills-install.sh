#!/bin/bash
# Stand-in for project-lifecycle-skills' install.sh / pi-install.sh in tests: links each skill
# folder into the target, and like the real installers skips a name that already exists as a
# real directory. Copied as install.sh (Claude: skills/) and pi-install.sh (pi: skills/ + skills-pi/).
set -e
root="$(cd "$(dirname "$0")" && pwd -P)"
if [ "$(basename "$0")" = "pi-install.sh" ]; then
    target="$HOME/.pi/agent/skills"; trees="skills skills-pi"
else
    target="$HOME/.claude/skills"; trees="skills"
fi
mkdir -p "$target"
for tree in $trees; do
    for dir in "$root/$tree"/*/; do
        [ -d "$dir" ] || continue
        link="$target/$(basename "$dir")"
        if [ -e "$link" ] && [ ! -L "$link" ]; then
            echo "warning: $(basename "$dir"): a directory already exists at $link" >&2
            continue
        fi
        ln -sfn "${dir%/}" "$link"
    done
done
