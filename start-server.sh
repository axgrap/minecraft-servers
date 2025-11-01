#!/bin/bash

# Simple script to start the active Minecraft server and generate mod packs
set -e

echo "🚀 Starting Minecraft server and mod pack generation..."

# Start both server and mod-server profiles
docker-compose --profile server --profile mod-server up -d

echo "⏳ Waiting for services to initialize..."
sleep 10

# Wait for the server to generate mods
echo "⏳ Waiting for server to generate mods (this takes about 3-5 minutes)..."
while [ ! -d "./data/mods" ] || [ "$(ls -1 ./data/mods 2>/dev/null | wc -l)" -lt 2 ]; do
    echo "  Still waiting for mods to download..."
    sleep 30
done

echo "✅ Mods are ready! Generating mod packs..."
docker-compose --profile mod-server restart pack-generator

echo ""
echo "=== SETUP COMPLETE ==="
echo ""
echo "Minecraft Server: Running on localhost:25565"
echo "Mod Distribution: http://localhost:8080"
echo ""
echo "Players can now:"
echo "1. Visit http://localhost:8080 to download mod packs"
echo "2. Choose from available options for the active server"
echo ""
echo "To stop services: docker-compose --profile server --profile mod-server down"
echo "To switch servers: Edit docker-compose.yml to uncomment a different server"