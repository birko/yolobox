#!/usr/bin/env bats
# Windows line endings never reach a box (TASK-023): yolobox-strip-crlf removes them in place and
# names each file, the image ships none, and a start repairs workspace copies an earlier image seeded.
#
# Needs Docker and an image built from this repo:
#   docker build -t yoloimage .   &&   bats tests/crlf.bats
# Override the image with YOLOBOX_IMAGE=<tag>.

export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"
VOLUME="yolobox-test-crlf-${BATS_ROOT_PID}"

teardown() {
    docker volume rm -f "$VOLUME" >/dev/null 2>&1 || true
}

@test "yolobox-strip-crlf removes CR in place, keeps owner and mode, and names only the files it changed" {
    run docker run --rm --entrypoint bash "$IMAGE" -c '
        set -e
        mkdir -p /tmp/t/sub && cd /tmp/t
        printf "set -g mouse on\r\nbind r source-file\r\n" > sub/crlf.conf
        printf "already\nunix\n" > lf.conf
        printf "\x00\r\n" > binary.bin
        printf "progress\r100%%\n" > midline-cr.log
        chown 1000:1000 sub/crlf.conf && chmod 640 sub/crlf.conf
        yolobox-strip-crlf /tmp/t 2>&1
        echo "--"
        stat -c "%u:%g %a" sub/crlf.conf
        printf "set -g mouse on\nbind r source-file\n" | cmp - sub/crlf.conf && echo content-ok
        printf "\x00\r\n" | cmp - binary.bin && echo binary-untouched
        printf "progress\r100%%\n" | cmp - midline-cr.log && echo midline-untouched'
    [ "$status" -eq 0 ]
    [[ "$output" == *"removed Windows line endings from /tmp/t/sub/crlf.conf"* ]]
    [ "$(grep -c 'removed Windows line endings' <<<"$output")" -eq 1 ]
    [[ "$output" == *"1000:1000 640"* ]]
    [[ "$output" == *"content-ok"* ]]
    [[ "$output" == *"binary-untouched"* ]]
    [[ "$output" == *"midline-untouched"* ]]
}

@test "the image ships no file with Windows line endings" {
    run docker run --rm --entrypoint bash "$IMAGE" -c '
        grep -rlI "$(printf "\r")" /usr/local/bin/entrypoint.sh /usr/local/bin/yolobox-strip-crlf \
            /usr/local/bin/deepseek_override /usr/local/bin/lifecycle-skills-update \
            /home/yolo/.tmux.conf /home/yolo/.selected_editor /home/yolo/.bash_history \
            /home/yolo/.local/bin /home/yolo/.pi/agent/skills /opt/yolobox/skills 2>/dev/null'
    [ -z "$output" ]
}

@test "a start removes CR from the workspace copies of .tmux.conf and .bash_history and logs it" {
    docker volume create "$VOLUME" >/dev/null
    docker run --rm -v "$VOLUME:/workspace" --entrypoint bash "$IMAGE" -c '
        mkdir -p /workspace/.home
        printf "set -g mouse on\r\n# my own line\r\n" > /workspace/.home/.tmux.conf
        printf "ls\r\ngit status\r\n" > /workspace/.home/.bash_history
        chown -R 1000:1000 /workspace/.home'
    run docker run --rm -v "$VOLUME:/workspace" "$IMAGE" true
    [ "$status" -eq 0 ]
    [[ "$output" == *"removed Windows line endings from /workspace/.home/.tmux.conf"* ]]
    [[ "$output" == *"removed Windows line endings from /workspace/.home/.bash_history"* ]]
    run docker run --rm -v "$VOLUME:/workspace" --entrypoint bash "$IMAGE" -c '
        printf "set -g mouse on\n# my own line\n" | cmp - /workspace/.home/.tmux.conf && echo tmux-ok
        printf "ls\ngit status\n" | cmp - /workspace/.home/.bash_history && echo history-ok
        stat -c "%u" /workspace/.home/.tmux.conf'
    [[ "$output" == *"tmux-ok"* ]]
    [[ "$output" == *"history-ok"* ]]
    [[ "$output" == *"1000"* ]]
}

@test "a start on a clean workspace reports nothing about line endings" {
    docker volume create "$VOLUME" >/dev/null
    run docker run --rm -v "$VOLUME:/workspace" "$IMAGE" true
    [ "$status" -eq 0 ]
    [[ "$output" != *"Windows line endings"* ]]
}
