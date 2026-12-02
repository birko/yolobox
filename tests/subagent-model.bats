#!/usr/bin/env bats
# The pi-subagents model override names a model that exists, also when this start could not
# discover models (TASK-002).
#   docker build -t yoloimage .   &&   bats tests/subagent-model.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
VOLUME="yolobox-test-subagent-${BATS_ROOT_PID}"
NETWORK="yolobox-test-subagent-${BATS_ROOT_PID}"
SERVER="yolobox-test-llm-${BATS_ROOT_PID}"
CONFIG=/workspace/.home/.pi/agent/extensions/pi-subagents/config.json

box() {
    docker run --rm -v "$VOLUME:/workspace" "$@" true
}

in_workspace() {
    docker run --rm -v "$VOLUME:/workspace" --entrypoint bash "$IMAGE" -c "$1"
}

override() {
    in_workspace "jq -r .modelOverride $CONFIG"
}

setup_file() {
    docker image inspect "$IMAGE" >/dev/null
    docker volume create "$VOLUME" >/dev/null
    docker network create "$NETWORK" >/dev/null
    # A stand-in LLM server: GET /v1/models lists two models.
    docker run -d --rm --name "$SERVER" --network "$NETWORK" --entrypoint bash "$IMAGE" -c \
        'mkdir -p /srv/v1 && echo "{\"data\":[{\"id\":\"served-a\"},{\"id\":\"served-b\"}]}" > /srv/v1/models && cd /srv && exec python3 -m http.server 8000' >/dev/null
}

teardown_file() {
    docker rm -f "$SERVER" >/dev/null 2>&1 || true
    docker network rm "$NETWORK" >/dev/null 2>&1 || true
    docker volume rm -f "$VOLUME" >/dev/null 2>&1 || true
}

@test "fresh workspace, no endpoint: the placeholder's model" {
    box "$IMAGE"
    [ "$(override)" = "work/default" ]
}

@test "endpoint reachable: the first discovered model" {
    for _ in $(seq 20); do
        docker run --rm --network "$NETWORK" --entrypoint curl "$IMAGE" -sf "http://$SERVER:8000/v1/models" >/dev/null && break
        sleep 1
    done
    box --network "$NETWORK" -e LLM_ENDPOINT="http://$SERVER:8000" "$IMAGE"
    [ "$(override)" = "work/served-a" ]
}

@test "endpoint gone on a later start: still the model models.json lists" {
    box "$IMAGE"
    in_workspace "jq -e '.providers.work.models[0].id == \"served-a\"' /workspace/.home/.pi/agent/models.json"
    [ "$(override)" = "work/served-a" ]
}
