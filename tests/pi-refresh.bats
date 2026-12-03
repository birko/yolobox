#!/usr/bin/env bats
# A rebuilt image's ~/.pi extensions and shipped skills reach an existing workspace,
# without touching the user's own state there (TASK-001).
#
# Needs Docker and an image built from this repo:
#   docker build -t yoloimage .   &&   bats tests/pi-refresh.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
NEWER="yolobox-test-newer:${BATS_ROOT_PID}"
VOLUME="yolobox-test-pi-refresh-${BATS_ROOT_PID}"

run_box() {
    # The entrypoint runs its start-up and then execs the given command, so `true`
    # gives a synchronous, one-shot container start on the shared workspace volume.
    docker run --rm -v "$VOLUME:/workspace" "$1" true
}

in_workspace() {
    docker run --rm -v "$VOLUME:/workspace" --entrypoint bash "$IMAGE" -c "$1"
}

setup_file() {
    docker image inspect "$IMAGE" >/dev/null
    docker volume create "$VOLUME" >/dev/null
    printf 'FROM %s\nRUN echo "newer image" >> /home/yolo/.pi/agent/skills/tdd/SKILL.md \\\n && rm -rf /home/yolo/.pi/agent/skills/wait-what\n' "$IMAGE" \
        | docker build -q -t "$NEWER" - >/dev/null
}

teardown_file() {
    docker volume rm -f "$VOLUME" >/dev/null 2>&1 || true
    docker image rm -f "$NEWER" >/dev/null 2>&1 || true
}

@test "first start seeds ~/.pi and records what the image shipped" {
    run_box "$IMAGE"
    in_workspace 'grep -qx agent/skills/tdd /workspace/.home/.pi/.yolobox-shipped'
    in_workspace 'grep -qx agent/extensions/pi-searxng /workspace/.home/.pi/.yolobox-shipped'
    in_workspace 'test -s /workspace/.home/.pi/.yolobox-shipped-stamp'
}

@test "user state is set up in the workspace" {
    in_workspace 'echo "{\"user\":\"kept\"}" > /workspace/.home/.pi/agent/models.json
                  mkdir -p /workspace/.home/.pi/agent/skills/my-own
                  echo mine > /workspace/.home/.pi/agent/skills/my-own/SKILL.md
                  rm /workspace/.home/.pi/agent/extensions/pi-subagents
                  mkdir -p /workspace/.home/.pi/agent/extensions/pi-subagents
                  echo old-copy > /workspace/.home/.pi/agent/extensions/pi-subagents/MARKER
                  mkdir -p /workspace/linked/grill-me && echo linked > /workspace/linked/grill-me/SKILL.md
                  rm -rf /workspace/.home/.pi/agent/skills/grill-me
                  ln -s /workspace/linked/grill-me /workspace/.home/.pi/agent/skills/grill-me'
}

@test "a newer image updates shipped content and removes what it no longer ships" {
    run run_box "$NEWER"
    [ "$status" -eq 0 ]
    [[ "$output" == *"refreshing image-owned"* ]]
    in_workspace 'grep -q "newer image" /workspace/.home/.pi/agent/skills/tdd/SKILL.md'
    in_workspace 'test ! -e /workspace/.home/.pi/agent/skills/wait-what'
    in_workspace '! grep -qx agent/skills/wait-what /workspace/.home/.pi/.yolobox-shipped'
}

@test "the user's own state survives the refresh" {
    in_workspace 'grep -q "\"user\":\"kept\"" /workspace/.home/.pi/agent/models.json'
    in_workspace 'grep -qx mine /workspace/.home/.pi/agent/skills/my-own/SKILL.md'
    in_workspace 'test -L /workspace/.home/.pi/agent/skills/grill-me && grep -qx linked /workspace/.home/.pi/agent/skills/grill-me/SKILL.md'
}

@test "the workspace holds links to the image's extensions, not copies" {
    for ext in anthropic-no-timeout pi-subagents pi-searxng; do
        in_workspace "[ \"\$(readlink /workspace/.home/.pi/agent/extensions/$ext)\" = /opt/yolobox/pi-extensions/$ext ]"
    done
}

@test "an extension copied into the workspace by an older image is replaced by the link" {
    in_workspace 'test -L /workspace/.home/.pi/agent/extensions/pi-subagents'
    in_workspace 'test ! -e /opt/yolobox/pi-extensions/pi-subagents/MARKER'
}

@test "recreating from the same image does not copy again" {
    run run_box "$NEWER"
    [ "$status" -eq 0 ]
    [[ "$output" != *"refreshing image-owned"* ]]
}
