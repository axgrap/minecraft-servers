#!/bin/bash

# Check status of mod packs and web server
echo "🎮 MINECRAFT SERVER MOD DISTRIBUTION STATUS"
echo "==========================================="
echo ""

# Check if web server is running
if curl -s http://localhost:8080 > /dev/null; then
    echo "✅ Web server running at: http://localhost:8080"
else
    echo "❌ Web server not running"
fi

echo ""
echo "📦 AVAILABLE MOD PACKS:"

# Check cobblemon
if [ -f "/Users/warmmilk/git/minecraft-servers/mod-packs/complete-installs/cobblemon-COMPLETE-INSTALL.zip" ]; then
    size=$(du -h "/Users/warmmilk/git/minecraft-servers/mod-packs/complete-installs/cobblemon-COMPLETE-INSTALL.zip" | cut -f1)
    echo "✅ Cobblemon Complete Installation: $size"
else
    echo "❌ Cobblemon Complete Installation: Not generated"
fi

if [ -f "/Users/warmmilk/git/minecraft-servers/mod-packs/cobblemon-client-pack.zip" ]; then
    size=$(du -h "/Users/warmmilk/git/minecraft-servers/mod-packs/cobblemon-client-pack.zip" | cut -f1)
    echo "✅ Cobblemon Regular Pack: $size"
else
    echo "❌ Cobblemon Regular Pack: Not generated"
fi

echo ""
echo "🎯 WHAT PLAYERS GET:"
echo ""
echo "🎁 COMPLETE INSTALLATION (Recommended):"
echo "  • PollyMC launcher (no Microsoft account required!)"
echo "  • All mods: Cobblemon, Waystones, EasyWhitelist, Fabric API, Balm, LuckPerms"
echo "  • All configuration files"
echo "  • Launch scripts for Windows, Mac, and Linux"
echo "  • Pre-configured server connection"
echo "  • Size: ~218MB"
echo ""
echo "📦 REGULAR MOD PACK:"
echo "  • Just mods and config files"
echo "  • Requires manual Minecraft + Fabric setup"
echo "  • Installation guide included"
echo "  • Size: ~60MB"
echo ""
echo "🚀 PLAYER INSTRUCTIONS:"
echo "  1. Visit: http://your-ip:8080"
echo "  2. Download 'COMPLETE INSTALLATION' (big orange button)"
echo "  3. Extract ZIP file anywhere"
echo "  4. Double-click launcher script:"
echo "     • Windows: PLAY-cobblemon-POLLYMC.bat"
echo "     • Mac/Linux: play-cobblemon-pollymc.sh"
echo "  5. Choose any username (no account needed!)"
echo "  6. Play immediately!"
echo ""
echo "💡 ADMIN TIPS:"
echo "  • Regenerate packs: ./scripts/generate-cobblemon-only.sh"
echo "  • View logs: docker logs minecraft-servers-cobblemon-1"
echo "  • Stop all: docker-compose --profile cobblemon --profile mod-server down"
echo ""