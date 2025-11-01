#!/bin/sh

# Simple script to detect the active server from docker-compose.yml
set -e

echo "🔍 Scanning docker-compose.yml for active server..."

# Look for uncommented server sections and extract their info
in_server_section=""
ACTIVE_SERVER=""
MINECRAFT_VERSION=""
FABRIC_VERSION=""
SERVER_TYPE=""

while IFS= read -r line; do
    # Skip comments
    if echo "$line" | grep -q "^[[:space:]]*#"; then
        continue
    fi
    
    # Detect server section start (service name at column 2)
    if echo "$line" | grep -q "^  [a-z][a-z0-9_-]*:"; then
        service_name=$(echo "$line" | sed 's/^  \([a-z][a-z0-9_-]*\):.*/\1/')
        if [ "$service_name" != "mod-distribution" ] && [ "$service_name" != "pack-generator" ]; then
            in_server_section="$service_name"
            echo "📋 Found active server: $service_name"
        else
            in_server_section=""
        fi
    fi
    
    # If we're in a server section, look for version info
    if [ -n "$in_server_section" ]; then
        if echo "$line" | grep -q "VERSION:"; then
            version=$(echo "$line" | sed 's/.*VERSION:[[:space:]]*["\047]*\([^"'\'']*\).*/\1/')
            if [ "$version" != "$line" ]; then  # Check if sed actually found something
                MINECRAFT_VERSION="$version"
            fi
        elif echo "$line" | grep -q "FABRIC_LOADER_VERSION:"; then
            version=$(echo "$line" | sed 's/.*FABRIC_LOADER_VERSION:[[:space:]]*["\047]*\([^"'\'']*\).*/\1/')
            if [ "$version" != "$line" ]; then
                FABRIC_VERSION="$version"
            fi
        elif echo "$line" | grep -q "TYPE:"; then
            type=$(echo "$line" | sed 's/.*TYPE:[[:space:]]*["\047]*\([^"'\'']*\).*/\1/')
            if [ "$type" != "$line" ]; then
                SERVER_TYPE=$(echo "$type" | tr '[:upper:]' '[:lower:]')
            fi
        fi
        
        # When we reach the end of this service (next service or end), save the data
        if echo "$line" | grep -q "^  [a-z].*:" && [ "$service_name" != "$in_server_section" ]; then
            if [ -n "$in_server_section" ]; then
                ACTIVE_SERVER="$in_server_section"
                break
            fi
        fi
    fi
done < /docker-compose.yml

# If we ended in a server section, use that
if [ -n "$in_server_section" ] && [ -z "$ACTIVE_SERVER" ]; then
    ACTIVE_SERVER="$in_server_section"
fi

# Check if we found an active server with data
if [ -z "$ACTIVE_SERVER" ]; then
    echo "❌ No active server found in docker-compose.yml"
    exit 1
fi

# Check if the server has mods
if [ ! -d "/server-data" ] || [ ! -d "/server-data/mods" ] || [ ! "$(ls -A "/server-data/mods" 2>/dev/null)" ]; then
    echo "❌ Server $ACTIVE_SERVER not ready (no mods found in /server-data)"
    exit 1
fi

# Set defaults if not found
if [ -z "$MINECRAFT_VERSION" ]; then
    MINECRAFT_VERSION="1.21.1"
fi
if [ -z "$FABRIC_VERSION" ] && [ "$SERVER_TYPE" = "fabric" ]; then
    FABRIC_VERSION="0.16.14"
fi

echo "✅ Active server: $ACTIVE_SERVER"
echo "   📋 Minecraft: $MINECRAFT_VERSION"
echo "   📋 Type: $SERVER_TYPE"
if [ -n "$FABRIC_VERSION" ]; then
    echo "   📋 Fabric: $FABRIC_VERSION"
fi

# Export the detected server info
export DETECTED_SERVERS="$ACTIVE_SERVER:$MINECRAFT_VERSION:$FABRIC_VERSION:$SERVER_TYPE:/server-data"

echo "✅ Server configuration ready for mod pack generation"