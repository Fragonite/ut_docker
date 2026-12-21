#!/bin/bash

ARCH="$1"
if [ "$ARCH" != "amd64" ] && [ "$ARCH" != "arm" ]; then
    echo "[precheck] Usage: $0 <amd64|arm>"
    exit 1
fi

source ./versions.env
if [ -f ./versions.urls ]; then
    source ./versions.urls
fi

mkdir -p resources

missing=0
dl_pids=()
dl_dests=()

check_cmd() {
    local cmd="$1"
    if command -v "$cmd" >/dev/null 2>&1; then
        echo "[ok]      tool: $cmd"
    else
        echo "[MISSING] tool: $cmd"
        missing=1
    fi
}

download() {
    local url="$1"
    local dest="$2"
    echo "[dl]      starting: $dest"
    wget -q --user-agent="Mozilla/5.0" "$url" -O "$dest"
    if [ ! -s "$dest" ]; then
        rm -f "$dest"
        echo "[FAILED]  download: $dest"
        return 1
    fi
    echo "[ok]      downloaded: $dest"
}

check_or_download() {
    local dest="resources/$1"
    local url="$2"
    if [ -s "$dest" ]; then
        echo "[ok]      file: $dest"
    elif [ -n "$url" ]; then
        download "$url" "$dest" &
        dl_pids+=("$!")
        dl_dests+=("$dest")
    else
        echo "[MISSING] file: $dest"
        missing=1
    fi
}

echo "=== Checking required tools ==="
for cmd in innoextract bzip2 tar wget unzip rsync crudini docker; do
    check_cmd "$cmd"
done

echo ""
echo "=== Checking required archives in resources/ ==="
if [ "$ARCH" = "amd64" ]; then
    OLDUNREAL_ARCHIVE="$OLDUNREAL_AMD64_ARCHIVE"
    OLDUNREAL_URL="$OLDUNREAL_AMD64_URL"
else
    OLDUNREAL_ARCHIVE="$OLDUNREAL_ARM64_ARCHIVE"
    OLDUNREAL_URL="$OLDUNREAL_ARM64_URL"
fi

check_or_download "$GOG_INSTALLER" ""
check_or_download "$OLDUNREAL_ARCHIVE" "$OLDUNREAL_URL"
check_or_download "$FNN_ARCHIVE" "$FNN_URL"
check_or_download "$CSB_ARCHIVE" "$CSB_URL"
check_or_download "$BP4_ARCHIVE" "$BP4_URL"
check_or_download "$XSERVERQUERY_ARCHIVE" "$XSERVERQUERY_URL"
check_or_download "$ACE_ARCHIVE" "$ACE_URL"

if [ "${#dl_pids[@]}" -gt 0 ]; then
    echo ""
    echo "=== Waiting for ${#dl_pids[@]} parallel download(s) ==="
    for i in "${!dl_pids[@]}"; do
        if ! wait "${dl_pids[$i]}"; then
            echo "[MISSING] file: ${dl_dests[$i]}"
            missing=1
        fi
    done
fi

echo ""
if [ "$missing" -ne 0 ]; then
    echo "[precheck] FAILED: install/add the missing items above before building."
    exit 1
fi

echo "[precheck] All checks passed!"
