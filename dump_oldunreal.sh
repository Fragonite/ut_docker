#!/bin/bash

set -e

ARCH="$1"

if [ "$ARCH" != "amd64" ] && [ "$ARCH" != "arm" ]; then
    echo "[ut_docker] Usage: $0 <amd64|arm>"
    exit 1
fi

source ./versions.env

mkdir -p resources
cd resources

# https://github.com/OldUnreal/UnrealTournamentPatches/releases
if [ "$ARCH" = "amd64" ]; then
    ARCHIVE="$OLDUNREAL_AMD64_ARCHIVE"
elif [ "$ARCH" = "arm" ]; then
    ARCHIVE="$OLDUNREAL_ARM64_ARCHIVE"
fi

mkdir -p tmp-oldunreal/oldunreal
tar -xjf "$ARCHIVE" -C tmp-oldunreal/oldunreal
rsync -a tmp-oldunreal/oldunreal ../build/
mkdir -p ../build/inis/System

cp ../build/oldunreal/System/Default.ini ../build/inis/System/UnrealTournament.ini
cp ../build/oldunreal/System/DefUser.ini ../build/inis/System/User.ini