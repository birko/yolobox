#!/usr/bin/env bats
# Browser MCP servers for agents (TASK-008): registered for Claude Code and pi, the box-browser skill
# linked, and the browser started only by the first tool call. Needs an image built with
# INSTALL_BROWSER=true; skipped otherwise:
#   docker build --build-arg INSTALL_BROWSER=true -t yolobrowser .
#   YOLOBOX_IMAGE=yolobrowser bats tests/browser-mcp.bats

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
BOX="yolobox-test-mcp-${BATS_ROOT_PID}"
VOLUME="yolobox-test-mcp-${BATS_ROOT_PID}"

as_user() {
    docker exec -u yolo "$BOX" bash -lc "$1"
}

browser_built() {
    [ "$(docker run --rm --entrypoint printenv "$IMAGE" INSTALL_BROWSER)" = "true" ]
}

# One MCP session against `browser-mcp <server>`: handshake, then the given request after a pause,
# printing the server's stdout.
mcp_session() {   # mcp_session <server> <request json>
    as_user "( printf '%s\n' \
        '{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"2025-06-18\",\"capabilities\":{},\"clientInfo\":{\"name\":\"t\",\"version\":\"1\"}}}' \
        '{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}'; sleep 5; printf '%s\n' '$2'; sleep 25 ) \
        | timeout 90 browser-mcp $1 2>/dev/null"
}

setup_file() {
    browser_built || return 0
    docker volume create "$VOLUME" >/dev/null
    docker run -d --name "$BOX" -v "$VOLUME:/workspace" "$IMAGE" >/dev/null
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

@test "both servers are registered for Claude Code and for pi" {
    for f in /home/yolo/.claude.json /home/yolo/.pi/agent/mcp.json; do
        as_user "jq -e '.mcpServers.playwright.command == \"browser-mcp\" and .mcpServers.playwright.args == [\"playwright\"]' $f"
        as_user "jq -e '.mcpServers[\"chrome-devtools\"].command == \"browser-mcp\" and .mcpServers[\"chrome-devtools\"].args == [\"devtools\"]' $f"
    done
}

@test "the box-browser skill is linked for Claude Code and pi" {
    as_user 'test -f ~/.claude/skills/box-browser/SKILL.md && test -f ~/.pi/agent/skills/box-browser/SKILL.md'
}

@test "listing the tools does not start the browser" {
    run mcp_session playwright '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
    [[ "$output" == *'"browser_navigate"'* ]]
    [ "$(docker exec "$BOX" pgrep -c -x Xvfb)" = "0" ]
}

@test "the first tool call starts the browser and the tool works" {
    run mcp_session playwright '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"browser_navigate","arguments":{"url":"data:text/html,<title>yolobox-mcp-ok</title>"}}}'
    [[ "$output" == *'"id":3'* ]]
    [[ "$output" == *"yolobox-mcp-ok"* ]]
    [ "$(docker exec "$BOX" pgrep -c -x Xvfb)" = "1" ]
}

@test "chrome-devtools-mcp sees the same browser" {
    run mcp_session devtools '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"list_pages","arguments":{}}}'
    [[ "$output" == *'"id":4'* ]]
    [[ "$output" == *"yolobox-mcp-ok"* ]]
    as_user browser-stop
}
