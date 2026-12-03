#!/usr/bin/env sh
set -e
MIRROR=https://github.com/helmfile/helmfile/releases/download
APP=helmfile
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl() {
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local archive_type="${5:-tar.gz}"
    local platform="${os}_${arch}"
    local file="${APP}_${ver}_${platform}.${archive_type}"
    # https://github.com/helmfile/helmfile/releases/download/v0.145.2/helmfile_0.145.2_linux_amd64.tar.gz
    local url="$MIRROR/v$ver/$file"
    local hash
    hash=$(awk -v f="$file" '$2 == f || $2 == "*" f { print $1 }' "$lchecksums")
    if ! printf '%s\n' "$hash" | grep -Eqx '[0-9a-f]{64}'; then
        echo "ERROR: no valid sha256 for $file in checksums of $ver (got '$hash')" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$hash"
}

dl_ver() {
    local ver="$1"
    # https://github.com/helmfile/helmfile/releases/download/v0.145.2/helmfile_0.145.2_checksums.txt
    local url="${MIRROR}/v${ver}/${APP}_${ver}_checksums.txt"
    local lchecksums="$DIR/${APP}_${ver}_checksums.txt"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"

    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux 386
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" windows 386
    dl "$ver" "$lchecksums" windows amd64
    dl "$ver" "$lchecksums" windows arm64
}

for v in "${@:-1.8.6}"; do
    dl_ver "$v"
done
