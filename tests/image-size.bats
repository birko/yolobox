#!/usr/bin/env bats
# Size savings that nothing else would catch coming undone (FEATURE-003, TASK-024): the build
# context keeps out the git history, local settings and lifecycle files (TASK-011), and the image
# carries no npm download cache (TASK-014). The build passes either way, so only these tests notice.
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
