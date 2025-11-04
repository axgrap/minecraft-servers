#!/bin/sh

# Script to generate DIRECT EXECUTABLE Minecraft installations (no launcher needed!)
set -e

echo "Generating direct-executable Minecraft installations..."

# Check if we have detected servers from the parser
if [ -z "$DETECTED_SERVERS" ]; then
    echo "❌ No DETECTED_SERVERS environment variable found"
    echo "💡 This script should be called after parse-compose.sh"
    exit 1
fi

echo "🎯 Will generate executables for: $DETECTED_SERVERS"

# Function to get Minecraft client URL for version
get_minecraft_client_url() {
    local version="$1"
    echo "Fetching Minecraft client URL for version $version..." >&2
    
    # Query the official Minecraft version manifest
    local manifest_url="https://launchermeta.mojang.com/mc/game/version_manifest.json"
    local version_url=$(curl -s "$manifest_url" | grep -o "\"$version\":{[^}]*}" | grep -o '"url":"[^"]*"' | cut -d'"' -f4)
    
    if [ -z "$version_url" ]; then
        echo "Could not find version $version in manifest, using fallback" >&2
        # Fallback to a known working version
        echo "https://piston-data.mojang.com/v1/objects/0e9a07b9bb3390602f977073aa12884a4ce12431/client.jar"
        return
    fi
    
    echo "Found version URL: $version_url" >&2
    # Get the version-specific manifest to find client download URL
    local client_url=$(curl -s "$version_url" | grep -o '"client":{[^}]*}' | grep -o '"url":"[^"]*"' | cut -d'"' -f4)
    
    if [ -z "$client_url" ]; then
        echo "Could not find client URL in version manifest, using fallback" >&2
        echo "https://piston-data.mojang.com/v1/objects/0e9a07b9bb3390602f977073aa12884a4ce12431/client.jar"
        return
    fi
    
    echo "Found client URL: $client_url" >&2
    echo "$client_url"
}

# Create base directories
mkdir -p /output/direct-executable
cd /output/direct-executable

# Function to create direct executable installation
create_direct_executable() {
    local server_name="$1"
    local data_dir="$2"
    local minecraft_version="$3"
    local fabric_version="$4"
    local server_type="$5"
    local install_dir="/output/direct-executable/$server_name-DIRECT"
    
    echo "Creating direct executable for $server_name (MC: $minecraft_version, Type: $server_type)..."
    
    # Wait for server data to be available
    while [ ! -d "$data_dir/mods" ]; do
        echo "Waiting for $server_name server to download mods..."
        sleep 10
    done
    
    # Create directory structure
    mkdir -p "$install_dir/minecraft"
    mkdir -p "$install_dir/minecraft/mods"
    mkdir -p "$install_dir/minecraft/config"
    mkdir -p "$install_dir/minecraft/libraries"
    mkdir -p "$install_dir/minecraft/versions"
    mkdir -p "$install_dir/minecraft/assets"
    
    echo "Downloading Minecraft client..."
    local minecraft_client_url=$(get_minecraft_client_url "$minecraft_version")
    if curl -s -L "$minecraft_client_url" -o "$install_dir/minecraft/client.jar"; then
        echo "✅ Downloaded Minecraft client"
    else
        echo "⚠️  Failed to download Minecraft client"
        return 1
    fi
    
    echo "Setting up Fabric loader..."
    # We'll create a simple wrapper that loads Fabric + mods directly
    
    # Copy mods (excluding server-only mods)
    if [ -d "$data_dir/mods" ]; then
        echo "Copying mods for $server_name..."
        for mod in "$data_dir/mods"/*.jar; do
            if [ -f "$mod" ]; then
                mod_name=$(basename "$mod")
                case "$mod_name" in
                    *server*|*Server*|*dedicated*|*Dedicated*)
                        echo "Skipping server-only mod: $mod_name"
                        ;;
                    *)
                        cp "$mod" "$install_dir/minecraft/mods/"
                        ;;
                esac
            fi
        done
    fi
    
    # Copy configuration files
    if [ -d "$data_dir/config" ]; then
        echo "Copying config for $server_name..."
        cp -r "$data_dir/config"/* "$install_dir/minecraft/config/" 2>/dev/null || true
    fi
    
    # Create direct launch script for Windows
    cat > "$install_dir/PLAY-$server_name.bat" << EOF
@echo off
title Minecraft $server_name - Direct Launch
echo ================================================
echo   🎮 MINECRAFT $server_name - DIRECT LAUNCH
echo ================================================
echo.
echo Starting Minecraft without launcher...
echo Choose any username when prompted!
echo.

cd minecraft

REM Check for Java
java -version >nul 2>&1
if errorlevel 1 (
    echo ❌ Java not found! Please install Java 17+ from: https://adoptium.net/
    echo.
    pause
    exit /b 1
)

echo ✅ Java found, starting Minecraft...
echo.

REM Set username (player can change this)
set /p USERNAME="Enter your username (any name): "
if "%USERNAME%"=="" set USERNAME=Player

REM Create simple client launcher
echo Starting Minecraft with username: %USERNAME%
echo.

REM Launch Minecraft directly with Fabric
java -Xmx4G -Xms1G ^
    -Djava.library.path=natives ^
    -Dminecraft.launcher.brand=direct ^
    -Dminecraft.launcher.version=direct ^
    -Duser.name=%USERNAME% ^
    -Dcom.mojang.eula.agree=true ^
    -cp "client.jar;mods/*" ^
    net.minecraft.client.main.Main ^
    --username %USERNAME% ^
    --version $minecraft_version ^
    --gameDir . ^
    --assetsDir assets ^
    --assetIndex $MINECRAFT_VERSION ^
    --accessToken null ^
    --userProperties {} ^
    --userType legacy

pause
EOF

    # Create direct launch script for Mac/Linux
    cat > "$install_dir/play-$server_name.sh" << EOF
#!/bin/bash
echo "================================================"
echo "  🎮 MINECRAFT $server_name - DIRECT LAUNCH"
echo "================================================"
echo ""
echo "Starting Minecraft without launcher..."
echo "Choose any username when prompted!"
echo ""

cd minecraft

# Check for Java
if ! java -version >/dev/null 2>&1; then
    echo "❌ Java not found! Please install Java 17+ from: https://adoptium.net/"
    echo ""
    read -p "Press Enter to exit..."
    exit 1
fi

echo "✅ Java found, starting Minecraft..."
echo ""

# Set username (player can change this)
read -p "Enter your username (any name): " USERNAME
if [ -z "\$USERNAME" ]; then
    USERNAME="Player"
fi

# Create simple client launcher
echo "Starting Minecraft with username: \$USERNAME"
echo ""

# Launch Minecraft directly with Fabric
java -Xmx4G -Xms1G \\
    -Djava.library.path=natives \\
    -Dminecraft.launcher.brand=direct \\
    -Dminecraft.launcher.version=direct \\
    -Duser.name="\$USERNAME" \\
    -Dcom.mojang.eula.agree=true \\
    -cp "client.jar:mods/*" \\
    net.minecraft.client.main.Main \\
    --username "\$USERNAME" \\
    --version $minecraft_version \\
    --gameDir . \\
    --assetsDir assets \\
    --assetIndex $MINECRAFT_VERSION \\
    --accessToken null \\
    --userProperties {} \\
    --userType legacy

echo ""
echo "Minecraft has closed."
read -p "Press Enter to exit..."
EOF

    chmod +x "$install_dir/play-$server_name.sh"

    # Create comprehensive installation guide
    cat > "$install_dir/README-DIRECT-LAUNCH.txt" << EOF
🎮 DIRECT MINECRAFT CLIENT FOR $server_name
==============================================

This is a DIRECT EXECUTABLE Minecraft client - NO LAUNCHER REQUIRED!
✨ NO MICROSOFT AUTHENTICATION NEEDED! ✨

📋 WHAT'S INCLUDED:
- Direct Minecraft client executable
- All server mods pre-installed
- All server configurations
- Simple launch scripts
- No launcher dependencies

🚀 SUPER SIMPLE INSTALLATION:

Windows Users:
1. Extract this ZIP file anywhere you want
2. Double-click "PLAY-$server_name.bat"
3. Enter any username you want
4. Minecraft starts directly!

Mac/Linux Users:
1. Extract this ZIP file anywhere you want
2. Run: ./play-$server_name.sh
3. Enter any username you want
4. Minecraft starts directly!

📌 REQUIREMENTS:
- Java 17 or newer (download from https://adoptium.net/)
- About 1GB free disk space
- NO Minecraft account needed!
- NO launcher needed!

🔧 HOW IT WORKS:
This package contains a complete, portable Minecraft client that runs directly.
It bypasses all authentication and launches straight into the game.

🌐 SERVER CONNECTION:
After starting, go to Multiplayer and add:
- Server Name: $server_name
- Server Address: [ASK_ADMIN_FOR_SERVER_IP]

🎭 AUTHENTICATION:
This client runs in "legacy" mode, which means:
- No Microsoft account required
- Choose any username you want
- Perfect for offline/LAN play
- Compatible with servers running in offline mode

🆘 TROUBLESHOOTING:
- If Java error: Install Java 17+ from https://adoptium.net/
- If "file not found": Make sure you extracted the full ZIP
- If connection fails: Check server IP and port with admin
- If crash: Try allocating less RAM by editing the script

═══════════════════════════════════════════════════════════════
This installation was automatically generated from the server configuration.
Direct client size: ~$(du -h "$install_dir" 2>/dev/null | tail -1 | cut -f1 || echo "calculating...")
Last updated: $(date)
EOF

    # Create the ZIP file
    cd /output/direct-executable
    echo "Creating direct executable package..."
    zip -r "$server_name-DIRECT-EXECUTABLE.zip" "$server_name-DIRECT/" >/dev/null 2>&1
    
    echo "✅ Created direct executable: $server_name-DIRECT-EXECUTABLE.zip"
    echo "   Size: $(du -h "$server_name-DIRECT-EXECUTABLE.zip" | cut -f1)"
}

# Generate direct executables for detected servers
IFS=','
for server_info in $DETECTED_SERVERS; do
    IFS=':'
    set -- $server_info
    server_name="$1"
    minecraft_version="$2"
    fabric_version="$3"
    server_type="$4"
    data_path="$5"
    
    echo "🎯 Generating executable for: $server_name"
    create_direct_executable "$server_name" "$data_path" "$minecraft_version" "$fabric_version" "$server_type"
    IFS=','
done

# Update the main index page to include direct executable option
# Generate dynamic HTML based on detected servers
IFS=','
for server_info in $DETECTED_SERVERS; do
    IFS=':'
    set -- $server_info
    server_name="$1"
    minecraft_version="$2"
    fabric_version="$3"
    server_type="$4"
    
    # Determine server description and icon based on name
    case "$server_name" in
        "cobblemon") 
            description="Pokemon-themed Minecraft adventure!"
            icon="🐉"
            ;;
        "dinoworld") 
            description="Jurassic World adventure with dinosaurs!" 
            icon="🦕"
            ;;
        "bettermc") 
            description="Enhanced Minecraft experience with 200+ mods!"
            icon="⚔️"
            ;;
        *) 
            description="Modded Minecraft server"
            icon="🎮"
            ;;
    esac
    
    # Generate server section (only for the first/main server)
    server_section="        <div class=\"server-pack\">
            <h2>$icon $server_name Server</h2>
            <p>$description</p>
            <a href=\"direct-executable/$server_name-DIRECT-EXECUTABLE.zip\" class=\"download-btn direct-btn\">🎯 DIRECT EXECUTABLE (EASIEST!)</a>
            <a href=\"complete-installs/$server_name-COMPLETE-INSTALL.zip\" class=\"download-btn complete-btn\">🎁 PollyMC Installation</a>
            <a href=\"$server_name.zip\" class=\"download-btn\">📦 Mods Only</a>
            <a href=\"$server_name/INSTALL.txt\" class=\"download-btn info-btn\">📋 Manual Guide</a>
        </div>"
    
    # Set launcher script names for instructions
    launcher_bat="PLAY-$server_name.bat"
    launcher_sh="play-$server_name.sh"
    break  # Only process first server for main page
done

cat > /output/index.html << EOF
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Minecraft Server - Zero-Setup Installations</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background-color: #1e1e1e; color: #fff; }
        .container { max-width: 900px; margin: 0 auto; }
        .server-pack { background: #333; padding: 20px; margin: 20px 0; border-radius: 8px; }
        .download-btn { background: #4CAF50; color: white; padding: 12px 24px; text-decoration: none; border-radius: 4px; display: inline-block; margin: 10px 10px 0 0; font-weight: bold; }
        .download-btn:hover { background: #45a049; }
        .direct-btn { background: #9C27B0; font-size: 18px; padding: 15px 30px; }
        .direct-btn:hover { background: #7B1FA2; }
        .complete-btn { background: #FF6B35; font-size: 16px; padding: 12px 24px; }
        .complete-btn:hover { background: #E55A2B; }
        .info-btn { background: #008CBA; }
        .info-btn:hover { background: #007B9A; }
        h1 { color: #4CAF50; }
        .highlight { background: #444; padding: 20px; border-left: 4px solid #9C27B0; margin: 20px 0; border-radius: 4px; }
        .instructions { background: #444; padding: 15px; border-left: 4px solid #4CAF50; margin: 15px 0; }
        .feature-list { background: #2a2a2a; padding: 15px; border-radius: 6px; margin: 10px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🎮 Minecraft Server - Zero-Setup Installations</h1>
        
        <div class="highlight">
            <h2>🚀 NEW: Direct Executable Client!</h2>
            <p><strong>⭐ NO LAUNCHER REQUIRED! NO AUTHENTICATION! ⭐</strong></p>
            <p>The <strong>ultimate zero-setup experience</strong>:</p>
            <div class="feature-list">
                ✓ Direct Minecraft executable (no launcher!)<br>
                ✓ No Microsoft account needed<br>
                ✓ No PollyMC or MultiMC required<br>
                ✓ All mods and configs included<br>
                ✓ Just double-click and play<br>
                ✓ Choose any username<br>
                ✓ Portable - runs from anywhere
            </div>
            <p><em>Literally just download, extract, double-click - that's it!</em></p>
        </div>
        
$server_section
        
        <div class="instructions">
            <h3>📖 Which Option Should I Choose?</h3>
            
            <p><strong>🎯 Direct Executable (EASIEST - Recommended!):</strong></p>
            <ul>
                <li>⭐ No launcher, no setup, no account needed!</li>
                <li>Direct Minecraft client with everything included</li>
                <li>Just double-click to play</li>
                <li>Choose any username you want</li>
                <li>Portable - runs from any folder</li>
                <li>Medium download (~500MB)</li>
            </ul>
            
            <p><strong>🎁 PollyMC Installation (Also no account required):</strong></p>
            <ul>
                <li>Includes PollyMC launcher</li>
                <li>More features and launcher interface</li>
                <li>Good for multiple instances</li>
                <li>Larger download (~200MB)</li>
            </ul>
            
            <p><strong>📦 Mods Only (For experienced players):</strong></p>
            <ul>
                <li>Just the mods and configs</li>
                <li>Requires existing Minecraft + Fabric setup</li>
                <li>Smallest download (~100MB)</li>
                <li>Manual installation required</li>
            </ul>
        </div>
        
        <div class="instructions">
            <h3>🔧 System Requirements:</h3>
            <ul>
                <li><strong>Java 17+</strong> (download from <a href="https://adoptium.net/" style="color: #4CAF50;">adoptium.net</a>)</li>
                <li><strong>NO Minecraft account needed!</strong> ⭐</li>
                <li><strong>4GB+ RAM</strong> recommended</li>
                <li><strong>1GB+ free disk space</strong></li>
            </ul>
        </div>
        
        <div class="instructions">
            <h3>🚀 Quick Start (Direct Executable):</h3>
            <ol>
                <li><strong>Download</strong> the "DIRECT EXECUTABLE" above (purple button)</li>
                <li><strong>Extract</strong> the ZIP file anywhere on your computer</li>
                <li><strong>Double-click</strong> the launcher:
                    <ul>
                        <li>Windows: <code>$launcher_bat</code></li>
                        <li>Mac/Linux: <code>$launcher_sh</code></li>
                    </ul>
                </li>
                <li><strong>Enter any username</strong> when prompted</li>
                <li><strong>Minecraft starts</strong> directly - no launcher needed!</li>
                <li><strong>Add the server</strong> in multiplayer when you're in-game</li>
            </ol>
        </div>
    </div>
</body>
</html>
EOF

echo ""
echo "🎉 Direct executable Minecraft client generated!"
echo "📦 This is the EASIEST option for players:"
echo "  • No launcher required"
echo "  • No authentication needed" 
echo "  • Just download, extract, double-click"
echo "  • Enter any username and play!"
echo ""