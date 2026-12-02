#!/usr/bin/env bats
# LIFECYCLE_SKILLS: the box fetches a skills repository at start and links its skills for
# Claude Code and pi; a failed fetch never stops the box and can be retried (TASK-004).
#
# Uses a fake skills repository on the test volume, so no network is needed.
#   docker build -t yoloimage .   &&   bats tests/lifecycle-skills.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
VOLUME="yolobox-test-lifecycle-${BATS_ROOT_PID}"
FAKE=/workspace/fake-skills
CLONE=/workspace/.home/project-lifecycle-skills

box() {
    # One-shot container start: the entrypoint runs, then execs the given command.
    docker run --rm -v "$VOLUME:/workspace" "$@"
}

# Writes stdin to a file on the volume.
put_file() {
    docker run --rm -i -v "$VOLUME:/workspace" --entrypoint bash "$IMAGE" -c "cat > '$1'"
}

in_workspace() {
    # Runs as root on files owned by the box user, so git's ownership check is relaxed here.
    docker run --rm -v "$VOLUME:/workspace" --entrypoint bash "$IMAGE" \
        -c "git config --global --add safe.directory '*'; $1"
}

setup_file() {
    docker image inspect "$IMAGE" >/dev/null
    docker volume create "$VOLUME" >/dev/null
}

teardown_file() {
    docker volume rm -f "$VOLUME" >/dev/null 2>&1 || true
}

@test "off by default: nothing is fetched" {
    run box "$IMAGE" true
    [ "$status" -eq 0 ]
    [[ "$output" != *"lifecycle"* ]]
    in_workspace "test ! -e $CLONE"
    in_workspace "test -d /workspace/.home/.pi/agent/skills/tdd && test ! -L /workspace/.home/.pi/agent/skills/tdd"
}

@test "a fake skills repository is prepared" {
    in_workspace "mkdir -p $FAKE/skills/demo-one $FAKE/skills/tdd && echo one > $FAKE/skills/demo-one/SKILL.md && echo lifecycle-tdd > $FAKE/skills/tdd/SKILL.md"
    put_file $FAKE/install.sh < "$BATS_TEST_DIRNAME/fixtures/fake-skills-install.sh"
    put_file $FAKE/pi-install.sh < "$BATS_TEST_DIRNAME/fixtures/fake-skills-install.sh"
    in_workspace "set -e
        git -C $FAKE init -q -b main
        git -C $FAKE add -A
        git -C $FAKE -c user.name=t -c user.email=t@t commit -q -m one
        chown -R 1000:1000 $FAKE"
}

@test "a failed fetch does not stop the box and says how to retry" {
    run box -e LIFECYCLE_SKILLS=true -e LIFECYCLE_SKILLS_REPO=/workspace/nope "$IMAGE" true
    [ "$status" -eq 0 ]
    [[ "$output" == *"lifecycle skills not updated"* ]]
    [[ "$output" == *"run 'lifecycle-skills-update' in the box to retry"* ]]
    in_workspace "test ! -e $CLONE"
}

@test "lifecycle-skills-update retries with the settings file once it is fixed" {
    # runuser keeps the container's environment, like a `docker exec -u yolo` shell: the bad
    # LIFECYCLE_SKILLS_REPO is still in it, and the fixed settings file must win.
    run box -e LIFECYCLE_SKILLS=true -e LIFECYCLE_SKILLS_REPO=/workspace/nope "$IMAGE" \
        bash -c "echo LIFECYCLE_SKILLS_REPO=$FAKE > /etc/yolobox/lifecycle-skills.env && runuser -u yolo -- lifecycle-skills-update"
    [ "$status" -eq 0 ]
    [[ "$output" == *"lifecycle-skills-update: cloned $FAKE"* ]]
    [[ "$output" == *"pi's own tdd skill set aside"* ]]
    in_workspace "test -L /workspace/.home/.claude/skills/demo-one"
}

@test "pi uses the lifecycle version of a skill it ships itself, and its own is kept aside" {
    in_workspace "[ \"\$(readlink /workspace/.home/.pi/agent/skills/tdd)\" = $CLONE/skills/tdd ]"
    in_workspace "grep -qx lifecycle-tdd /workspace/.home/.pi/agent/skills/tdd/SKILL.md"
    in_workspace "test -f /workspace/.home/.pi/agent/skills-disabled/tdd/SKILL.md && ! grep -qx lifecycle-tdd /workspace/.home/.pi/agent/skills-disabled/tdd/SKILL.md"
    in_workspace "test -L /workspace/.home/.claude/skills/tdd"
}

@test "a start with the option on links the skills for Claude Code and pi, as the user" {
    run box -e LIFECYCLE_SKILLS=true -e LIFECYCLE_SKILLS_REPO=$FAKE "$IMAGE" true
    [ "$status" -eq 0 ]
    [[ "$output" == *"lifecycle-skills-update: updated $FAKE"* ]]
    [[ "$output" != *"set aside"* ]]
    [[ "$output" != *"already exists"* ]]
    in_workspace "[ \"\$(readlink /workspace/.home/.claude/skills/demo-one)\" = $CLONE/skills/demo-one ]"
    in_workspace "test -L /workspace/.home/.pi/agent/skills/demo-one"
    in_workspace "[ \"\$(stat -c %u /workspace/.home/.claude/skills/demo-one)\" = 1000 ]"
}

@test "a later start picks up new skills without cloning again" {
    in_workspace "set -e
        mkdir -p $FAKE/skills/demo-two && echo two > $FAKE/skills/demo-two/SKILL.md
        git -C $FAKE add -A && git -C $FAKE -c user.name=t -c user.email=t@t commit -q -m two
        chown -R 1000:1000 $FAKE"
    run box -e LIFECYCLE_SKILLS=true -e LIFECYCLE_SKILLS_REPO=$FAKE "$IMAGE" true
    [ "$status" -eq 0 ]
    [[ "$output" == *"updated"* ]]
    [[ "$output" != *"cloned"* ]]
    in_workspace "test -L /workspace/.home/.claude/skills/demo-two"
}

@test "LIFECYCLE_SKILLS_REF pins a commit" {
    first="$(in_workspace "git -C $FAKE rev-list --max-parents=0 HEAD")"
    run box -e LIFECYCLE_SKILLS=true -e LIFECYCLE_SKILLS_REPO=$FAKE -e LIFECYCLE_SKILLS_REF="$first" "$IMAGE" true
    [ "$status" -eq 0 ]
    in_workspace "[ \"\$(git -C $CLONE rev-parse HEAD)\" = $first ]"
}
