#!/usr/bin/env bats
# SSH host keys live with the workspace, not the image: a box keeps its identity across rebuilds and
# recreates, and a new workspace gets its own (TASK-019).
#
# Needs Docker and an image built from this repo:
#   docker build -t yoloimage .   &&   bats tests/ssh-host-keys.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
NEWER="yolobox-test-hostkeys-newer:${BATS_ROOT_PID}"
VOLUME="yolobox-test-hostkeys-${BATS_ROOT_PID}"
OTHER="yolobox-test-hostkeys-other-${BATS_ROOT_PID}"
BOX="yolobox-test-hostkeys-${BATS_ROOT_PID}"

# The box's ed25519 fingerprint, read from the key sshd uses after a start on the given volume.
fingerprint() {
    docker run --rm -v "$1:/workspace" "$2" ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub | awk '$NF == "(ED25519)" {print $2}'
}

setup_file() {
    docker image inspect "$IMAGE" >/dev/null
    docker volume create "$VOLUME" >/dev/null
    docker volume create "$OTHER" >/dev/null
    # A different build of the image: an extra layer is enough to make it a new image.
    printf 'FROM %s\nRUN echo rebuilt > /etc/yolobox-rebuilt\n' "$IMAGE" | docker build -q -t "$NEWER" - >/dev/null
}

teardown_file() {
    docker rm -f "$BOX" >/dev/null 2>&1 || true
    docker volume rm -f "$VOLUME" "$OTHER" >/dev/null 2>&1 || true
    docker image rm -f "$NEWER" >/dev/null 2>&1 || true
}

@test "the image carries no SSH host keys" {
    run docker run --rm --entrypoint sh "$IMAGE" -c 'ls /etc/ssh/ssh_host_* 2>/dev/null'
    [ -z "$output" ]
}

@test "first start generates host keys into the workspace, root-only" {
    run docker run --rm -v "$VOLUME:/workspace" "$IMAGE" true
    [ "$status" -eq 0 ]
    [[ "$output" == *"generated new SSH host keys"* ]]
    run docker run --rm -v "$VOLUME:/workspace" --entrypoint sh "$IMAGE" -c \
        'stat -c "%a %U" /workspace/.ssh-host-keys /workspace/.ssh-host-keys/ssh_host_ed25519_key; ls /workspace/.ssh-host-keys'
    [ "${lines[0]}" = "700 root" ]
    [ "${lines[1]}" = "600 root" ]
    [[ "$output" == *ssh_host_rsa_key* && "$output" == *ssh_host_ecdsa_key* ]]
}

@test "a rebuilt image on the same workspace keeps the host key" {
    first="$(fingerprint "$VOLUME" "$IMAGE")"
    run docker run --rm -v "$VOLUME:/workspace" "$NEWER" true
    [[ "$output" != *"generated new SSH host keys"* ]]
    [ -n "$first" ]
    [ "$(fingerprint "$VOLUME" "$NEWER")" = "$first" ]
}

@test "a new workspace gets its own host key" {
    a="$(fingerprint "$OTHER" "$IMAGE")"; b="$(fingerprint "$VOLUME" "$IMAGE")"
    [ -n "$a" ] && [ -n "$b" ] && [ "$a" != "$b" ]
}

@test "a missing key type is generated and the others are kept" {
    first="$(fingerprint "$VOLUME" "$IMAGE")"
    [ -n "$first" ]
    docker run --rm -v "$VOLUME:/workspace" --entrypoint sh "$IMAGE" -c 'rm /workspace/.ssh-host-keys/ssh_host_rsa_key*'
    [ "$(fingerprint "$VOLUME" "$IMAGE")" = "$first" ]
    docker run --rm -v "$VOLUME:/workspace" --entrypoint sh "$IMAGE" -c 'test -s /workspace/.ssh-host-keys/ssh_host_rsa_key'
}

@test "sshd serves the workspace's host key" {
    want="$(fingerprint "$VOLUME" "$IMAGE")"
    [ -n "$want" ]
    docker run -d --name "$BOX" -v "$VOLUME:/workspace" "$IMAGE" >/dev/null
    for _ in $(seq 60); do
        got="$(docker exec "$BOX" sh -c 'ssh-keyscan -t ed25519 -p 22 127.0.0.1 2>/dev/null | ssh-keygen -lf - 2>/dev/null' | awk '{print $2}')" || true
        [ -n "$got" ] && break
        sleep 1
    done
    [ "$got" = "$want" ]
}
