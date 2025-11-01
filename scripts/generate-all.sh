#!/bin/sh

# Master script to generate all mod packs using docker-compose configuration
set -e

echo "🚀 Starting dynamic mod pack generation..."

# First, parse the docker-compose file to get server configurations
echo "📋 Step 1: Detecting server configuration..."
. /scripts/detect-server.sh

if [ -z "$DETECTED_SERVERS" ]; then
    echo "❌ No active servers detected. Exiting."
    exit 1
fi

echo "🎯 Step 2: Generating basic mod packs..."
/scripts/generate-packs.sh

echo "🎯 Step 3: Generating direct executables..."  
/scripts/generate-direct-executable.sh

echo ""
echo "✅ All mod packs generated successfully!"
echo "🌐 Access them at: http://your-server-ip:8080"
echo "📦 Generated for servers: $(echo "$DETECTED_SERVERS" | tr ',' ' ' | cut -d':' -f1)"