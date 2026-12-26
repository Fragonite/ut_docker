#!/bin/bash
set -e

# Run after dump_gog.sh and dump_oldunreal.sh
ARCH="$1"

if [ "$ARCH" != "amd64" ] && [ "$ARCH" != "arm" ]; then
    echo "[ut_docker] Usage: $0 <amd64|arm>"
    exit 1
fi

source ./versions.env

mkdir -p resources
cd resources

mkdir -p mutators/System
# mkdir -p mutators/Music
# mkdir -p mutators/Sounds
mkdir -p mutators/Textures
# mkdir -p mutators/Maps

mkdir -p ../build/mutators/System

# FragNewNet v367
# https://ut99.org/viewtopic.php?t=15699
mkdir -p unpack/fnn367
unzip -o "$FNN_ARCHIVE" -d unpack/fnn367
rsync -a unpack/fnn367/fnn367.u unpack/fnn367/fnn367.int ../build/mutators/System
rsync -a unpack/fnn367/BPSkins/BP1H367.u unpack/fnn367/BPSkins/BP4H367.u ../build/mutators/System
rsync -a unpack/fnn367/FragNewNet.ini ../build/inis/System/FragNewNet.ini

sed -i 's/^ServerActors=UWeb.WebServer/&\nServerActors=fnn367.NewNetServer/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerPackages=TSkMSkins/&\nServerPackages=fnn367/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerPackages=TSkMSkins/&\nServerPackages=BP1H367/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerPackages=TSkMSkins/&\nServerPackages=BP4H367/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerPackages=TSkMSkins/&\nServerPackages=SkeletalChars/' ../build/inis/System/UnrealTournament.ini

crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.UTPure MinClientRate 50000
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.UTPure MaxClientRate 50000
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.UTPure 'PlayerPacks[0]' BP1
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.UTPure 'PlayerPacks[1]' BP4

crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoInvisibility False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoAmplifier False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoShieldBelt False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoArmor False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoThighPads False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoMedBoxes False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoVials False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.NoItemsMap bNoJumpBoots False
crudini --set --ini-options=nospace ../build/inis/System/FragNewNet.ini fnn367.GiveWeapons bNoRedeemerOnMap False

# Classic ScoreBoard v15
# https://ut99.org/viewtopic.php?t=15881
mkdir -p unpack/classicscoreboard
unzip -o "$CSB_ARCHIVE" -d unpack/classicscoreboard
rsync -a unpack/classicscoreboard/csb15.u unpack/classicscoreboard/csb15.int ../build/mutators/System

sed -i 's/^ServerActors=UWeb.WebServer/&\nServerActors=csb15.ClassicActor/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerPackages=TSkMSkins/&\nServerPackages=csb15/' ../build/inis/System/UnrealTournament.ini

cat << EOF > ../build/inis/System/ClassicSB.ini
[csb15.ClassicSB]
CountryFlagsPackage=CountryFlags3
bMapAuthor=False
bBotIcons=False
EOF

# # https://ut99.org/viewtopic.php?t=15633
# wget --user-agent="Mozilla/5.0" https://github.com/Deaod/VoteSys/releases/download/v11b/VoteSys_v11b.zip -O unpack/votesys.zip
# ...

# Bonus Pack 4
mkdir -p unpack/utbonuspack4
unzip -o "$BP4_ARCHIVE" -d unpack/utbonuspack4
rsync -a unpack/utbonuspack4/* ../build/mutators

# XServerQuery
# https://ut99.org/viewtopic.php?t=6061
mkdir -p unpack/xserverquery
unzip -o "$XSERVERQUERY_ARCHIVE" -d unpack/xserverquery
rsync -a unpack/xserverquery/XServerQuery.u ../build/mutators/System

sed -i 's/^ServerActors=IpServer.UdpServerQuery/ServerActors=XServerQuery.XServerQuery/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerActors=IpServer.UdpServerUplink/ServerActors=XServerQuery.XServerUplink/g' ../build/inis/System/UnrealTournament.ini

cat << EOF >> ../build/inis/System/UnrealTournament.ini


[XServerQuery.XServerQuery]
netAddress=
homepage=
bSendMailURL=False
bShowProtection=hidden
bShowSpectators=True
bShowPlayerCountry=True
iMaxConnPerIPPerSec=2
iNumPacketsBeforBlock=8
iNumSecToBlockIP=5
bLogSpecialQuerys=False
bLogUnknownQuerys=False
bShowTimeStamp=True
bShowAdvancedTimeStamp=False

EOF

# IpToCountry
# The zip is included with XServerQuery
mkdir -p unpack/xserverquery/iptocountry
unzip -o "unpack/xserverquery/IpToCountry-1.6 (20220122).zip" -d unpack/xserverquery/iptocountry
rsync -a unpack/xserverquery/iptocountry/ipToCountry.u ../build/mutators/System
rsync -a unpack/xserverquery/iptocountry/IpToCountry_AOL.u ../build/mutators/System
rsync -a unpack/xserverquery/iptocountry/CountryFlags3.utx ../build/mutators/Textures
rsync -a unpack/xserverquery/iptocountry/IpToCountry.ini ../build/inis/System/IpToCountry.ini

sed -i 's/^ServerActors=UWeb.WebServer/&\nServerActors=ipToCountry.LinkActor/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerPackages=TSkMSkins/&\nServerPackages=IpToCountry_AOL/' ../build/inis/System/UnrealTournament.ini

# ServerUtils
rsync -a ../ServerUtils/ServerUtils.u ../build/mutators/System
# sed -i 's/^ServerActors=UWeb.WebServer/&\nServerActors=ServerUtils.ServerUtils/' ../build/inis/System/UnrealTournament.ini
sed -i 's/^ServerPackages=TSkMSkins/&\nServerPackages=ServerUtils/' ../build/inis/System/UnrealTournament.ini

# ACE Anticheat v1.4g
mkdir -p unpack/ace14g
unzip -o "$ACE_ARCHIVE" -d unpack/ace14g
rsync -a unpack/ace14g/System/* ../build/mutators/System
if [ "$ARCH" = "amd64" ]; then
    rsync -a unpack/ace14g/System64/* ../build/mutators/System
elif [ "$ARCH" = "arm" ]; then
    rsync -a unpack/ace14g/SystemARM64/* ../build/mutators/System
fi
mkdir -p ../build/mutators/Logs ../build/mutators/Shots
if [ -f ../ACEFileList-ACEv14g.txt ]; then
    rsync -a ../ACEFileList-ACEv14g.txt ../build/mutators/System/
fi

sed -i 's/^ServerActors=UWeb.WebServer/&\nServerActors=NPLoader_v27.NPLActor/' ../build/inis/System/UnrealTournament.ini

cat << EOF >> ../build/inis/System/UnrealTournament.ini


[ACEv14g_S.ACEActor]
; Networking options
ACEPort=0
bAllowOtherPorts=true
bAutoFindWANIp=true
bCacheWANIP=true
WANQueryServer[0]=utgl.unrealadmin.org/ip.php
ForcedWANIP=
; Screenshot options
SShotPath=../Shots/
SShotPrefix=[ACE]
SShotTimeOut=40.0
bSShotWhenKick=true
AdminPass=
; Filelist options
bAutoUpdateFileList=true
FileListName=ACEFileList.txt
FileListPath=./
; Tweaklist options
TweakListName=ACETweakList.txt
bAutoUpdateTweakList=true
TweakListPath=./
; Logging options
LogPath=../Logs/
LogPrefix=[ACE]
bLogKick=true
bVerboseLogging=false
; Autoconfig options
bAutoConfig=true
AutoConfigPackage=ACEv14_AutoConfig
UPackages[0]=
NativePackages[0]=
PackageHelperClass=PackageHelper_v15.PHActor
; Checking options
HandshakeTimeout=30.0
InitialCheckTimeout=70.0
PeriodicCheckInterval=45.0
PeriodicCheckVariance=15.0
PeriodicCheckTimeout=60.0
bStrictSystemLibraryChecks=false
bCheckSpectators=true
bEnableAntiTweak=false
; Thread Watchdog (detects SuspendThread attacks)
bEnableThreadWatchdog=false
ThreadWatchdogThreshold=60
ThreadWatchdogStrikes=2
; Experimental Settings
bMemoryReaderDetection=false
MemoryReaderAction=0
bMemoryReaderIgnoreSigned=true
bCodeInjectionDetection=false
CodeInjectionAction=0
bCodeInjectionIgnoreSigned=true
; Miscellaneous
bAllowCrosshairScaling=true
bShowLogo=true
LogoXPos=10
LogoYPos=-100
HUDMutatorClass=IACEv14.ACEHUDMutator
bCreateEndShots=false

EOF