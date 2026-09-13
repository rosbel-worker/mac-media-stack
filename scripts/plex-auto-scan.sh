#!/bin/bash
# plex-auto-scan.sh — trigger a Plex Movies library scan
# Used by Hermes cron to keep Plex in sync with Radarr imports

set -euo pipefail

PLEX_TOKEN=$(defaults read com.plexapp.plexmediaserver PlexOnlineToken 2>/dev/null || echo "")
if [ -z "$PLEX_TOKEN" ]; then
    TOKEN_FILE="$HOME/Library/Application Support/Plex Media Server/.LocalAdminToken"
    PLEX_TOKEN=$(cat "$TOKEN_FILE" 2>/dev/null || echo "")
fi

if [ -z "$PLEX_TOKEN" ]; then
    echo "ERROR: Could not get Plex token"
    exit 1
fi

# Only scan if a scan is not already running
REFRESHING=$(curl -s "http://127.0.0.1:32400/library/sections?X-Plex-Token=$PLEX_TOKEN" | grep -o 'refreshing="[01]"' | head -1 | grep -o '[01]')
if [ "$REFRESHING" = "1" ]; then
    echo "Scan already in progress, skipping"
    exit 0
fi

# Trigger Movies (section 1) and TV Shows (section 2) scan
curl -s -X POST "http://127.0.0.1:32400/library/sections/1/refresh?X-Plex-Token=$PLEX_TOKEN" > /dev/null
curl -s -X POST "http://127.0.0.1:32400/library/sections/2/refresh?X-Plex-Token=$PLEX_TOKEN" > /dev/null
echo "Plex library scan triggered for Movies + TV Shows"
