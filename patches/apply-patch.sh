#!/bin/bash
set -eu

PACKAGES_TO_INSTALL=()

PATCH_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

apply_patch() {
    COMMIT_SHA=$(jq -r '.commit.sha' <<<$(curl https://api.github.com/repos/outloudvi/misskey/branches/$1))
    echo "Applying branch $1 (SHA1: ${COMMIT_SHA})"
    wget -O - https://github.com/outloudvi/misskey/commit/${COMMIT_SHA}.patch | git apply
}

apply_local_patches() {
    local patch
    for patch in "${PATCH_DIR}"/*.patch; do
        if git apply --check "${patch}" 2>/dev/null; then
            echo "Applying local patch $(basename "${patch}")"
            git apply "${patch}"
        else
            echo "Skipping local patch $(basename "${patch}") (does not apply to this tree)"
        fi
    done
}

apply_packages() {
    for i in "${PACKAGES_TO_INSTALL[@]}"; do
        DIR=$(echo "$i" | cut -d":" -f 1)
        PACKS=$(echo "$i" | cut -d":" -f 2)
        pushd "packages/$DIR"
        for j in $(echo "$PACKS" | tr ',' '\n'); do
            echo Installing "$j" to "$DIR"
            npx pnpm@8 install "$j"
        done
        popd
    done
}

update_version() {
    sed -i -E 's/"version": "(.*)"/"version": "\1-mkoutv"/' package.json
}

post_apply_packages() {
    rm -rf **/node_modules
}

shopt -s globstar
apply_local_patches
shopt -u globstar
