#!/usr/bin/env bats
# The optional extra tools (INSTALL_EXTRAS, TASK-017): mc, expect, sshpass, screen and xmllint are
# present by default and absent when built with INSTALL_EXTRAS=false. Adapts to the image under test:
#   docker build -t yoloimage .                                      &&  bats tests/extras.bats
#   docker build --build-arg INSTALL_EXTRAS=false -t yolonoextras .  &&  YOLOBOX_IMAGE=yolonoextras bats tests/extras.bats

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"

as_user() {
    docker run --rm --entrypoint su "$IMAGE" - yolo -c "$1"
}

extras_built() {
    [ "$(docker run --rm --entrypoint printenv "$IMAGE" INSTALL_EXTRAS)" = "true" ]
}

@test "the image records whether the extra tools were built in" {
    run docker run --rm --entrypoint printenv "$IMAGE" INSTALL_EXTRAS
    [ "$status" -eq 0 ]
    [[ "$output" == "true" || "$output" == "false" ]]
}

@test "with INSTALL_EXTRAS the box user has all five extra tools" {
    extras_built || skip "image built with INSTALL_EXTRAS=false"
    as_user 'command -v mc expect sshpass screen xmllint >/dev/null && mc --version >/dev/null'
}

@test "without INSTALL_EXTRAS none of the extra tools is installed" {
    extras_built && skip "image built with INSTALL_EXTRAS=true"
    as_user '! command -v mc && ! command -v expect && ! command -v sshpass && ! command -v screen && ! command -v xmllint'
}
