#!/bin/bash
set -eu

ini=./System/UnrealTournament.ini
set -- ./System/FragonNet*.u
if [[ $# != 1 || ! -f $1 || ! $1 =~ /FragonNet[0-9]+\.u$ ]]; then
    echo "Expected exactly one versioned FragonNet package" >&2
    exit 1
fi
pkg=$(basename "$1" .u)
if ! grep -qx "ServerPackages=$pkg" "$ini" || grep -Eiq '^Server(Actors|Packages)=fnn[0-9]+' "$ini"; then
    echo "Rebuild the server INIs for $pkg before starting" >&2
    exit 1
fi
printf '[%s.FragonNet]\nUdpBindPort=17780\nUdpSideChannelPort=7780\n' "$pkg" > ./System/FragonNet.ini

set_ini() {
    local value
    value=$(printf '%s' "$2" | sed 's/[\\&|]/\\&/g')
    sed -i "s|^$1=.*|$1=$value|" "$ini"
}
if [[ -n ${ADMIN_PASSWORD:-} ]]; then set_ini AdminPassword "$ADMIN_PASSWORD"; fi
if [[ -n ${REDIRECT_URL:-} ]]; then set_ini RedirectToURL "${REDIRECT_URL%/}/"; fi

bin="./System/ucc-bin-$(dpkg --print-architecture)"
children=()
shutdown() {
    kill "${children[@]}" 2>/dev/null || true
    wait || true
}
trap shutdown EXIT
trap 'exit 0' TERM INT
pose-relay server &
children+=("$!")
if [[ -n ${REDIRECT_URL:-} || -n ${WEBHOOK_SECRET:-} ]]; then
    UCC_BIN="$bin" ut_http_util &
    children+=("$!")
fi
"$bin" Server "DM-Deck16][?mutator=$pkg.FragonNet,ServerUtils.ServerUtils" -lanplay -nohomedir &
children+=("$!")

# Never leave a match running without the pose relay.
wait -n || exit $?
echo "A server process stopped unexpectedly" >&2
exit 1
