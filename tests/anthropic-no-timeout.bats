#!/usr/bin/env bats
# A model on the `anthropic-no-timeout` api is reachable from one-shot pi and from a pi-subagents
# child process, against a stand-in Anthropic Messages server (TASK-020).
#
# Needs Docker and an image built from this repo with INSTALL_PI=true (the default):
#   docker build -t yoloimage .   &&   bats tests/anthropic-no-timeout.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"

# Runs the given pi command as the box user, with the stand-in server on 127.0.0.1:8001 and a
# models.json whose `slow` provider uses the anthropic-no-timeout api.
with_slow_model() {
    docker run --rm -i --user yolo --entrypoint bash "$IMAGE" -c '
        cat > /tmp/fake-anthropic.js
        node /tmp/fake-anthropic.js & sleep 1
        mkdir -p ~/.pi/agent
        cat > ~/.pi/agent/models.json <<J
{ "providers": { "slow": { "baseUrl": "http://127.0.0.1:8001", "api": "anthropic-no-timeout", "apiKey": "x",
  "models": [ { "id": "m1", "name": "m1", "contextWindow": 8000, "maxTokens": 1000 } ] } } }
J
        '"$1" < "$BATS_TEST_DIRNAME/fixtures/fake-anthropic.js"
}

setup_file() {
    docker image inspect "$IMAGE" >/dev/null
}

setup() {
    docker run --rm --entrypoint sh "$IMAGE" -c 'command -v pi' >/dev/null || skip "image built without pi"
}

@test "one-shot pi reaches a model on the anthropic-no-timeout api" {
    run with_slow_model 'timeout 60 pi -p hi --model slow/m1 --no-tools'
    [[ "$output" != *"No API provider registered"* ]]
    [[ "$output" == *PONG-FROM-FAKE* ]]
}

@test "a pi-subagents child process reaches it with the extension passed by extraExtensions" {
    # The argument shape pi-subagents uses for a child (--no-extensions, then the extension by path).
    run with_slow_model 'timeout 60 pi --mode json -p --no-session --no-skills --no-extensions --no-tools \
        --extension ~/.pi/agent/extensions/anthropic-no-timeout/index.ts --models slow/m1 hi'
    [[ "$output" != *"No API provider registered"* ]]
    [[ "$output" == *PONG-FROM-FAKE* ]]
}
