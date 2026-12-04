#!/usr/bin/env bats
# The optional browser stack (INSTALL_BROWSER): absent by default, and when built in, every piece
# runs as the box user (TASK-006). Adapts to the image under test:
#   docker build -t yoloimage .                                  &&  bats tests/browser-stack.bats
#   docker build --build-arg INSTALL_BROWSER=true -t yolobrowser .  &&  YOLOBOX_IMAGE=yolobrowser bats tests/browser-stack.bats

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"

as_user() {
    docker run --rm --entrypoint su "$IMAGE" - yolo -c "$1"
}

browser_built() {
    [ "$(docker run --rm --entrypoint printenv "$IMAGE" INSTALL_BROWSER)" = "true" ]
}

@test "the image records whether the browser stack was built in" {
    run docker run --rm --entrypoint printenv "$IMAGE" INSTALL_BROWSER
    [ "$status" -eq 0 ]
    [[ "$output" == "true" || "$output" == "false" ]]
}

@test "without INSTALL_BROWSER nothing of the stack is installed" {
    browser_built && skip "image built with INSTALL_BROWSER=true"
    as_user '! command -v chromium && ! command -v Xvfb && ! command -v x11vnc && ! command -v websockify && ! command -v browser-start && ! command -v browser-stop && ! command -v browser-mcp && test ! -d /opt/ms-playwright && test ! -d /opt/yolobox/skills/box-browser'
}

@test "with INSTALL_BROWSER the box user can run Chromium, and it renders a page" {
    browser_built || skip "image built without INSTALL_BROWSER"
    as_user 'chromium --version'
    run as_user 'echo "<title>yolobox-ok</title>" > /tmp/t.html && chromium --headless=new --no-sandbox --disable-gpu --dump-dom file:///tmp/t.html'
    [ "$status" -eq 0 ]
    [[ "$output" == *"yolobox-ok"* ]]
}

@test "with INSTALL_BROWSER the display, VNC and noVNC pieces are present" {
    browser_built || skip "image built without INSTALL_BROWSER"
    as_user 'command -v Xvfb && command -v x11vnc && command -v websockify && test -f /usr/share/novnc/vnc.html'
}

@test "without INSTALL_BROWSER a box start registers no browser MCP servers and links no skill" {
    browser_built && skip "image built with INSTALL_BROWSER=true"
    run docker run --rm "$IMAGE" bash -c 'jq -e "[.mcpServers // {} | .[] | select(.command == \"browser-mcp\")] | length == 0" /home/yolo/.claude.json 2>/dev/null || test ! -s /home/yolo/.claude.json; test ! -e /home/yolo/.claude/skills/box-browser'
    [ "$status" -eq 0 ]
}
