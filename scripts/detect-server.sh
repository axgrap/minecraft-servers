#!/bin/sh

# Ultra-simple script for single-server dynamic setup
set -e

echo "🔍 Detecting active server configuration..."

# Check if server data exists
if [ ! -d "/server-data" ] || [ ! -d "/server-data/mods" ] || [ ! "$(ls -A "/server-data/mods" 2>/dev/null)" ]; then
    echo "❌ No server data found in /server-data/mods"
    exit 1
fi

# Try to detect server type from the compose file
# TODO remove defaults, and fail fast if not detected
# TODO conform to the itzg/minecraft-server image standards
SERVER_TYPE="fabric"
MINECRAFT_VERSION="1.21.1"
FABRIC_VERSION="0.16.14"
SERVER_NAME="minecraft"

# Look for specific patterns to identify the server
if grep -q "bettermc" /docker-compose.yml 2>/dev/null; then
    SERVER_NAME="bettermc"
    # BetterMC uses Fabric but we'll check the compose for version
    if grep -q "MODRINTH_MODPACK.*better-mc" /docker-compose.yml; then
        SERVER_TYPE="modrinth"
        MINECRAFT_VERSION="1.21.1"  # BetterMC v26.5 uses 1.21.1
    fi
elif grep -q "cobblemon" /docker-compose.yml 2>/dev/null; then
    SERVER_NAME="cobblemon"
    SERVER_TYPE="fabric"
    MINECRAFT_VERSION="1.21.1"
    FABRIC_VERSION="0.16.14"
elif grep -q "dinoworld\|jurassic" /docker-compose.yml 2>/dev/null; then
    SERVER_NAME="dinoworld"
    SERVER_TYPE="modrinth"
    MINECRAFT_VERSION="1.21.1"
fi

echo "✅ Detected server: $SERVER_NAME"
echo "   📋 Type: $SERVER_TYPE"
echo "   📋 Minecraft: $MINECRAFT_VERSION"
if [ "$SERVER_TYPE" = "fabric" ] && [ -n "$FABRIC_VERSION" ]; then
    echo "   📋 Fabric: $FABRIC_VERSION"
fi

# Export the configuration
export DETECTED_SERVERS="$SERVER_NAME:$MINECRAFT_VERSION:$FABRIC_VERSION:$SERVER_TYPE:/server-data"

echo "✅ Configuration ready: $DETECTED_SERVERS"