#!/usr/bin/env bats
# pi's web tools (the pi-searxng extension) work, and the extension carries only its runtime
# dependencies: no TypeScript, no dev dependencies, no second copy of pi (TASK-013).
# A stand-in model calls the tools; a stand-in page and SearXNG answer them, so no network is used.
#
# Needs Docker and an image built from this repo with INSTALL_PI=true (the default):
#   docker build -t yoloimage .   &&   bats tests/pi-web-tools.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
EXT=/opt/yolobox/pi-extensions/pi-searxng

# Asks the stand-in model to call one tool ("TOOL=<name> ARGS=<json>") and prints pi's answer.
call_tool() {
    docker run --rm -i --user yolo --entrypoint bash "$IMAGE" -c '
        cat > /tmp/fake.js
        node /tmp/fake.js & sleep 1
        mkdir -p ~/.pi/agent
        cat > ~/.pi/agent/models.json <<J
{ "providers": { "fake": { "baseUrl": "http://127.0.0.1:8001", "api": "anthropic-messages", "apiKey": "x",
  "models": [ { "id": "m1", "name": "m1", "contextWindow": 100000, "maxTokens": 1000 } ] } } }
J
        SEARXNG_URL=http://127.0.0.1:8002 timeout 60 pi -p "TOOL=$0 ARGS=$1" --model fake/m1' "$1" "$2" \
        < "$BATS_TEST_DIRNAME/fixtures/fake-tool-model.js"
}

setup() {
    docker run --rm --entrypoint sh "$IMAGE" -c 'command -v pi' >/dev/null || skip "image built without pi"
}

@test "web_fetch returns a page as Markdown" {
    run call_tool web_fetch '{"url":"http://127.0.0.1:8002/page"}'
    [[ "$output" == *"## Fixture heading"* ]]
    [[ "$output" == *"quick brown fox"* ]]
}

@test "internet_search returns SearXNG results" {
    run call_tool internet_search '{"query":"anything"}'
    [[ "$output" == *"Fake Result Title"* ]]
    [[ "$output" == *"http://example.test/r"* ]]
}

@test "the extension ships its build output and runtime dependencies only" {
    run docker run --rm --entrypoint sh "$IMAGE" -c "
        test -f $EXT/dist/index.js && test -d $EXT/node_modules/linkedom && echo runtime-ok
        test -e $EXT/node_modules/typescript && echo has-typescript
        test -e $EXT/node_modules/@earendil-works/pi-coding-agent && echo has-pi-copy
        true"
    [[ "$output" == *runtime-ok* ]]
    [[ "$output" != *has-typescript* ]]
    [[ "$output" != *has-pi-copy* ]]
}
