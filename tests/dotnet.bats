#!/usr/bin/env bats
# The optional .NET SDK (INSTALL_DOTNET, TASK-015): present by default, absent when built with
# INSTALL_DOTNET=false. Adapts to the image under test:
#   docker build -t yoloimage .                                      &&  bats tests/dotnet.bats
#   docker build --build-arg INSTALL_DOTNET=false -t yolonodotnet .  &&  YOLOBOX_IMAGE=yolonodotnet bats tests/dotnet.bats

# Git Bash on Windows rewrites arguments that look like paths before docker sees them.
export MSYS_NO_PATHCONV=1

IMAGE="${YOLOBOX_IMAGE:-yoloimage}"

as_user() {
    docker run --rm --entrypoint su "$IMAGE" - yolo -c "$1"
}

dotnet_built() {
    [ "$(docker run --rm --entrypoint printenv "$IMAGE" INSTALL_DOTNET)" = "true" ]
}

@test "the image records whether the .NET SDK was built in" {
    run docker run --rm --entrypoint printenv "$IMAGE" INSTALL_DOTNET
    [ "$status" -eq 0 ]
    [[ "$output" == "true" || "$output" == "false" ]]
}

@test "with INSTALL_DOTNET the box user has the .NET 10 SDK" {
    dotnet_built || skip "image built with INSTALL_DOTNET=false"
    run as_user 'dotnet --version'
    [ "$status" -eq 0 ]
    [[ "$output" =~ ^10\. ]]
}

@test "without INSTALL_DOTNET there is no .NET SDK in the image" {
    dotnet_built && skip "image built with INSTALL_DOTNET=true"
    as_user '! command -v dotnet && test ! -e /usr/share/dotnet && test ! -e /usr/lib/dotnet'
}
