#!/usr/bin/env bats
# browser-start / browser-stop in a running box (TASK-007). Needs an image built with
# INSTALL_BROWSER=true; skipped otherwise:
#   docker build --build-arg INSTALL_BROWSER=true -t yolobrowser .
#   YOLOBOX_IMAGE=yolobrowser bats tests/browser-run.bats

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
BOX="yolobox-test-browser-${BATS_ROOT_PID}"
VOLUME="yolobox-test-browser-${BATS_ROOT_PID}"

as_user() {
    docker exec -u yolo "$BOX" bash -lc "$1"
}

# Ports in /proc/net/tcp listening state (0A), as "address:port" hex pairs.
listeners() {
    docker exec "$BOX" awk 'NR>1 && $4=="0A" {print $2}' /proc/net/tcp
}

browser_built() {
    [ "$(docker run --rm --entrypoint printenv "$IMAGE" INSTALL_BROWSER)" = "true" ]
}

setup_file() {
    browser_built || return 0
    docker volume create "$VOLUME" >/dev/null
    docker run -d --name "$BOX" -v "$VOLUME:/workspace" "$IMAGE" >/dev/null
    # Wait until the entrypoint has handed over to sshd.
    for _ in $(seq 60); do
        [ "$(docker exec "$BOX" ps -o comm= -p 1)" = "sshd" ] && return 0
        sleep 1
    done
    return 1
}

teardown_file() {
    docker rm -f "$BOX" >/dev/null 2>&1 || true
    docker volume rm -f "$VOLUME" >/dev/null 2>&1 || true
}

setup() {
    browser_built || skip "image built without INSTALL_BROWSER"
}

@test "browser-start brings up noVNC and Chromium's DevTools endpoint" {
    run as_user browser-start
    [ "$status" -eq 0 ]
    [[ "$output" == *"ssh -p"*"-L 6080:localhost:6080"* ]]
    [[ "$output" == *"http://localhost:6080/vnc.html"* ]]
    as_user 'curl -sf http://127.0.0.1:6080/vnc.html >/dev/null'
    as_user 'curl -sf http://127.0.0.1:9222/json/version | grep -q Chrome'
}

@test "everything listens on 127.0.0.1 only" {
    run listeners
    # 5900 VNC = 170C, 6080 noVNC = 17C0, 9222 DevTools = 2406
    [[ "$output" == *"0100007F:170C"* ]]
    [[ "$output" == *"0100007F:17C0"* ]]
    [[ "$output" == *"0100007F:2406"* ]]
    [[ "$output" != *"00000000:170C"* ]]
    [[ "$output" != *"00000000:17C0"* ]]
    [[ "$output" != *"00000000:2406"* ]]
}

@test "a second browser-start does not start a second set" {
    before="$(docker exec "$BOX" pgrep -c -x Xvfb)"
    # Time-limited: a lock held by the running browser would make this wait forever.
    run as_user 'timeout 30 browser-start'
    [ "$status" -eq 0 ]
    [[ "$output" == *"already running"* ]]
    [ "$(docker exec "$BOX" pgrep -c -x Xvfb)" = "$before" ]
}

@test "the browser profile is kept in the workspace" {
    as_user 'test -d /workspace/.home/browser-profile/Default'
}

@test "browser-stop leaves nothing running or listening" {
    run as_user browser-stop
    [ "$status" -eq 0 ]
    [[ "$output" == *"stopped"* ]]
    sleep 2
    run listeners
    [[ "$output" != *":170C"* && "$output" != *":17C0"* && "$output" != *":2406"* ]]
    [ "$(docker exec "$BOX" ps -eo stat,comm --no-headers | grep -vE '^Z' | grep -cE 'Xvfb|x11vnc|websockify|chrome')" = "0" ]
    run as_user browser-stop
    [[ "$output" == *"not running"* ]]
}
