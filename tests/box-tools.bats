#!/usr/bin/env bats
# The toolset the box documents still works with system packages installed without recommends
# (TASK-016): python3 for deepseek_override, HTTPS with certificates, and the everyday tools
# listed by name because no recommendation brings them in any more.
# The HTTPS tests need internet access from the machine running them, as the image build does.

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"

as_user() {
    docker run --rm --entrypoint su "$IMAGE" - yolo -c "$1"
}

@test "deepseek_override runs on the image's python3" {
    run as_user 'python3 --version'
    [ "$status" -eq 0 ]
    [[ "$output" == "Python 3."* ]]
    # Without arguments it prints its usage and exits 2; a missing interpreter would exit 127.
    run as_user 'deepseek_override'
    [ "$status" -eq 2 ]
    [[ "$output" == *"usage: deepseek_override"* ]]
}

@test "git clones over HTTPS and curl verifies certificates" {
    as_user 'git clone -q --depth 1 https://github.com/birko/yolobox /tmp/x && test -f /tmp/x/Dockerfile && curl -fsSI https://github.com >/dev/null'
}

@test "the documented tools and the everyday ones are present" {
    as_user 'ssh -V && tmux -V && vim --version >/dev/null && jq --version && echo "\$HOME" | envsubst >/dev/null \
        && command -v mc wget gpg unzip xz expect sshpass screen sudo xmllint less file patch xxd bzip2 >/dev/null'
}

@test "software-properties-common and systemd are not installed" {
    run as_user 'dpkg-query -W -f "\${Status}" software-properties-common systemd 2>/dev/null'
    [[ "$output" != *"install ok installed"* ]]
}
