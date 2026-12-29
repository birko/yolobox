#!/usr/bin/env bats
# What the build would not notice coming undone (FEATURE-003, TASK-024, TASK-026): the build
# context keeps out the git history, local settings, lifecycle files (TASK-011) and the local
# files .gitignore hides under home/yolo (TASK-026), and the image carries no npm download cache
# (TASK-014). The build passes either way, so only these tests notice.
#
# Needs Docker and an image built from this repo:
#   docker build -t yoloimage .   &&   bats tests/image-size.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
REPO="$BATS_TEST_DIRNAME/.."
PROBE="$REPO/.env.bats-probe-${BATS_ROOT_PID}"
CTX_IMAGE="yolobox-test-context-${BATS_ROOT_PID}"

teardown() {
    rm -f "$PROBE"
    if [ -f "$BATS_TEST_TMPDIR/made" ]; then
        (cd "$REPO" && while IFS= read -r p; do [ -n "$p" ] && rm -f "$p"; done < "$BATS_TEST_TMPDIR/made")
        rm -rf "$REPO/home/yolo/.pi/agent/extensions/bats-probe-${BATS_ROOT_PID}"
        rmdir "$REPO/home/yolo/.config" "$REPO/home/yolo/.claude" 2>/dev/null || true
    fi
    docker rmi -f "$CTX_IMAGE" >/dev/null 2>&1 || true
}

@test "the build context leaves out git history, local settings and lifecycle files" {
    echo "KEY=not-a-real-secret" > "$PROBE"
    # A relative context: Git Bash on Windows hands docker an absolute /c/... path unconverted.
    cd "$REPO"
    printf 'FROM %s\nCOPY . /ctx\n' "$IMAGE" | docker build -q -t "$CTX_IMAGE" -f - . >/dev/null
    run docker run --rm --entrypoint ls "$CTX_IMAGE" -A /ctx
    [ "$status" -eq 0 ]
    [[ "$output" == *"Dockerfile"* ]]
    for kept_out in .git .env .claude .github helperrepos docs tasks tests "$(basename "$PROBE")"; do
        if grep -qx -- "$kept_out" <<<"$output"; then
            echo "in the build context: $kept_out"
            return 1
        fi
    done
}

@test "the image carries no npm download cache" {
    run docker run --rm --entrypoint bash "$IMAGE" -c 'find / -xdev -type d -name _cacache 2>/dev/null'
    [ -z "$output" ]
}

@test "the build context leaves out the local files .gitignore hides under home/yolo" {
    # COPY home/yolo/ ships whatever the context holds there, and these can carry logins (TASK-026).
    # A probe is made only where nothing exists, and only probes are removed afterwards.
    cd "$REPO"
    local made=()
    for p in home/yolo/.gitconfig home/yolo/.claude.json \
             "home/yolo/.config/bats-probe-${BATS_ROOT_PID}" "home/yolo/.claude/bats-probe-${BATS_ROOT_PID}" \
             "home/yolo/.pi/agent/extensions/bats-probe-${BATS_ROOT_PID}/node_modules/x"; do
        [ -e "$p" ] && continue
        mkdir -p "$(dirname "$p")" && echo "token=not-a-real-secret" > "$p" && made+=("$p")
    done
    printf '%s\n' "${made[@]}" > "$BATS_TEST_TMPDIR/made"
    printf 'FROM %s\nCOPY . /ctx\n' "$IMAGE" | docker build -q -t "$CTX_IMAGE" -f - . >/dev/null
    run docker run --rm --entrypoint sh "$CTX_IMAGE" -c '
        cd /ctx/home/yolo
        ls -d .bash_history .gitconfig .claude.json .config .claude .pi/agent/extensions/*/node_modules 2>/dev/null'
    [[ "$output" == *".bash_history"* ]]
    [[ "$output" != *".gitconfig"* ]]
    [[ "$output" != *".claude.json"* ]]
    [[ "$output" != *".config"* ]]
    [[ "$output" != *".claude"* ]]
    [[ "$output" != *"node_modules"* ]]
}
