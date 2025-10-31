#!/bin/sh

# Script to generate client mod packs from server configurations
set -e

echo "Generating mod packs for clients..."

# Create output directories
mkdir -p /output/cobblemon /output/dinoworld /output/bettermc
mkdir -p /output/cobblemon/mods /output/dinoworld/mods /output/bettermc/mods

# Function to create a client mod pack
create_mod_pack() {
    local server_name="$1"
    local data_dir="$2"
    local output_dir="/output/$server_name"
    
    echo "Processing $server_name..."
    
    # Wait for server data to be available
    while [ ! -d "$data_dir/mods" ]; do
        echo "Waiting for $server_name server to download mods..."
        sleep 10
    done
    
    # Copy mods (excluding server-only mods)
    if [ -d "$data_dir/mods" ]; then
        for mod in "$data_dir/mods"/*.jar; do
            if [ -f "$mod" ]; then
                # Skip server-only mods
                mod_name=$(basename "$mod")
                case "$mod_name" in
                    *server*|*Server*)
                        echo "Skipping server-only mod: $mod_name"
                        ;;
                    *)
                        cp "$mod" "$output_dir/mods/"
                        ;;
                esac
            fi
        done
    fi
    
    # Copy configuration files
    if [ -d "$data_dir/config" ]; then
        cp -r "$data_dir/config" "$output_dir/"
    fi
    
    # Create launcher profile
    cat > "$output_dir/launcher_profiles.json" << EOF
{
  "profiles": {
    "$server_name": {
      "created": "$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)",
      "gameDir": "$(pwd)/$server_name",
      "icon": "Furnace",
      "lastUsed": "$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)",
      "lastVersionId": "fabric-loader-0.16.14-1.21.1",
      "name": "$server_name",
      "type": "custom"
    }
  },
  "settings": {
    "enableAdvanced": false,
    "enableAnalytics": false,
    "enableHistorical": false,
    "enableReleases": true,
    "enableSnapshots": false,
    "keepLauncherOpen": false,
    "profileSorting": "ByLastPlayed",
    "showGameLog": false,
    "showMenu": false,
    "soundOn": false
  }
}
EOF

    # Create server connection info
    cat > "$output_dir/servers.dat" << 'EOF'
# This is a binary file that Minecraft generates
# Players should add this server manually in multiplayer:
# Server Name: $server_name
# Server Address: your-server-ip:port
EOF

    # Create installation instructions
    cat > "$output_dir/INSTALL.txt" << EOF
=== $server_name Client Installation ===

1. Install Minecraft Java Edition
2. Install Fabric Loader 0.16.14 for Minecraft 1.21.1
   - Download from: https://fabricmc.net/use/installer/
   
3. Copy the 'mods' folder to your Minecraft instance directory:
   - Windows: %appdata%/.minecraft/
   - macOS: ~/Library/Application Support/minecraft/
   - Linux: ~/.minecraft/
   
4. Copy the 'config' folder to the same location

5. Start Minecraft with the Fabric 1.21.1 profile

6. Add server in Multiplayer:
   - Server Name: $server_name
   - Server Address: [ASK_SERVER_ADMIN_FOR_IP]

Need help? Contact the server admin!
EOF

    # Create zip file
    cd /output
    zip -r "$server_name-client-pack.zip" "$server_name/"
    
    echo "Created client pack: $server_name-client-pack.zip"
}

# Generate packs for each server
if [ -d "/cobblemon-data" ]; then
    create_mod_pack "cobblemon" "/cobblemon-data"
fi

if [ -d "/dinoworld-data" ]; then
    create_mod_pack "dinoworld" "/dinoworld-data"
fi

if [ -d "/bettermc-data" ]; then
    create_mod_pack "bettermc" "/bettermc-data"
fi

# Create index page
cat > /output/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Minecraft Server Mod Packs</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background-color: #1e1e1e; color: #fff; }
        .container { max-width: 800px; margin: 0 auto; }
        .server-pack { background: #333; padding: 20px; margin: 20px 0; border-radius: 8px; }
        .download-btn { background: #4CAF50; color: white; padding: 10px 20px; text-decoration: none; border-radius: 4px; display: inline-block; margin: 10px 5px 0 0; }
        .download-btn:hover { background: #45a049; }
        .info-btn { background: #008CBA; }
        .info-btn:hover { background: #007B9A; }
        h1 { color: #4CAF50; }
        .instructions { background: #444; padding: 15px; border-left: 4px solid #4CAF50; margin: 15px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🎮 Minecraft Server Mod Packs</h1>
        <p>Download the appropriate mod pack for the server you want to join:</p>
        
        <div class="server-pack">
            <h2>🐉 Cobblemon Server</h2>
            <p>Pokemon-themed adventure with Cobblemon, Waystones, and more!</p>
            <a href="cobblemon-client-pack.zip" class="download-btn">📦 Download Cobblemon Pack</a>
            <a href="cobblemon/INSTALL.txt" class="download-btn info-btn">📋 Installation Guide</a>
        </div>
        
        <div class="server-pack">
            <h2>🦕 Dino World Server</h2>
            <p>Jurassic World adventure with dinosaurs and prehistoric creatures!</p>
            <a href="dinoworld-client-pack.zip" class="download-btn">📦 Download Dino World Pack</a>
            <a href="dinoworld/INSTALL.txt" class="download-btn info-btn">📋 Installation Guide</a>
        </div>
        
        <div class="server-pack">
            <h2>⚡ Better MC Server</h2>
            <p>Enhanced Minecraft experience with performance and quality-of-life mods!</p>
            <a href="bettermc-client-pack.zip" class="download-btn">📦 Download Better MC Pack</a>
            <a href="bettermc/INSTALL.txt" class="download-btn info-btn">📋 Installation Guide</a>
        </div>
        
        <div class="instructions">
            <h3>📖 General Instructions:</h3>
            <ol>
                <li>Download the mod pack for your desired server</li>
                <li>Extract the ZIP file</li>
                <li>Follow the INSTALL.txt instructions included in each pack</li>
                <li>Make sure you have Minecraft Java Edition and Fabric Loader installed</li>
                <li>Contact the server admin if you need help!</li>
            </ol>
        </div>
    </div>
</body>
</html>
EOF

echo "All mod packs generated successfully!"
echo "Access them at: http://your-server-ip:8080"