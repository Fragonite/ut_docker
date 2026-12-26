#!/bin/bash
# Run after dump_gog.sh, dump_oldunreal.sh, dump_mutators.sh

set -e

ARCH="$1"

if [ "$ARCH" != "amd64" ] && [ "$ARCH" != "arm" ]; then
    echo "[ut_docker] Usage: $0 <amd64|arm>"
    exit 1
fi

mkdir -p resources
cd resources

crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini IpDrv.TcpNetDriver MaxClientRate 100000
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini IpDrv.TcpNetDriver NetServerMaxTickRate 100
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini IpDrv.TcpNetDriver LanServerMaxTickRate 100
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Engine.DemoRecDriver MaxClientRate 100000
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Engine.DemoRecDriver NetServerMaxTickRate 100
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Engine.DemoRecDriver LanServerMaxTickRate 100
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Engine.GameReplicationInfo ServerName 'DECK16][ ALL WEAPONS HIGH PERFORMANCE 2027'
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Engine.GameReplicationInfo ShortName 'DECK16][ ALL WEAPONS'
crudini --set --ini-options=nospace ../build/inis/System/User.ini Botpack.ChallengeBotInfo bAdjustSkill False
crudini --set --ini-options=nospace ../build/inis/System/User.ini Botpack.ChallengeBotInfo bRandomOrder False
crudini --set --ini-options=nospace ../build/inis/System/User.ini Botpack.ChallengeBotInfo Difficulty 7
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Botpack.DeathMatchPlus MinPlayers 3
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Botpack.DeathMatchPlus FragLimit 50
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Botpack.DeathMatchPlus TimeLimit 20
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Botpack.DeathMatchPlus bChangeLevels False
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Botpack.DeathMatchPlus bForceRespawn True
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Botpack.DeathMatchPlus NetWait 1
# crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini Botpack.DeathMatchPlus RestartWait 0
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini IpServer.UdpServerUplink DoUplink True
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini IpServer.UdpServerUplink UpdateMinutes 1
crudini --set --ini-options=nospace ../build/inis/System/UnrealTournament.ini UWeb.WebServer bEnabled False

# Swap bot slots 0/1/2 with Arachne (19), Liche (20), Loque (24)
swap_bots() {
    local a="$1"
    local b="$2"
    local ini="../build/inis/System/User.ini"
    for key in BotNames BotClasses BotSkins BotFaces BotTeams; do
        local va vb
        va=$(crudini --get "$ini" Botpack.ChallengeBotInfo "${key}[${a}]")
        vb=$(crudini --get "$ini" Botpack.ChallengeBotInfo "${key}[${b}]")
        crudini --set --ini-options=nospace "$ini" Botpack.ChallengeBotInfo "${key}[${a}]" "$vb"
        crudini --set --ini-options=nospace "$ini" Botpack.ChallengeBotInfo "${key}[${b}]" "$va"
    done
}
swap_bots 0 19
swap_bots 1 20
swap_bots 2 24

# Set combat stats from ChallengeBotInfo.uc for Arachne (0), Liche (1), Loque (2)
# Deviation from vanilla: Arachne (SniperRifle -> ShockRifle) and Liche (none -> ShockRifle)
USER_INI="../build/inis/System/User.ini"
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'BotAccuracy[0]' '0.600000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'CombatStyle[0]' '-0.500000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'Alertness[0]' '0.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'StrafingAbility[0]' '0.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'Camping[0]' '0.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'FavoriteWeapon[0]' 'Botpack.ShockRifle'

crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'BotAccuracy[1]' '0.500000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'CombatStyle[1]' '-1.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'Alertness[1]' '0.300000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'StrafingAbility[1]' '0.500000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'Camping[1]' '0.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'FavoriteWeapon[1]' 'Botpack.ShockRifle'

crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'BotAccuracy[2]' '1.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'CombatStyle[2]' '0.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'Alertness[2]' '0.300000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'StrafingAbility[2]' '0.500000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'Camping[2]' '0.000000'
crudini --set --ini-options=nospace "$USER_INI" Botpack.ChallengeBotInfo 'FavoriteWeapon[2]' ''