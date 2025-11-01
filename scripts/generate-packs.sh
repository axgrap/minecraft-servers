#!/bin/sh

# Script to generate client mod packs from server configurations
set -e

echo "Generating mod packs for clients..."

# Check if we have detected servers from the parser
if [ -z "$DETECTED_SERVERS" ]; then
    echo "❌ No DETECTED_SERVERS environment variable found"
    echo "💡 This script should be called after parse-compose.sh"
    exit 1
fi

echo "📦 Will generate packs for: $DETECTED_SERVERS"

# Function to create a client mod pack
create_mod_pack() {
    local server_name="$1"
    local data_dir="$2"
    local minecraft_version="$3"
    local fabric_version="$4"
    local server_type="$5"
    local output_dir="/output/$server_name"
    
    echo "Processing $server_name (MC: $minecraft_version, Type: $server_type)..."
    
    # Create output directory
    mkdir -p "$output_dir"
    mkdir -p "$output_dir/mods"
    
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
      "lastVersionId": "fabric-loader-$fabric_version-$minecraft_version",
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
    zip -r "$server_name.zip" "$server_name/"
    
    echo "Created client pack: $server_name.zip"
}

# Generate packs for detected servers
IFS=','
for server_info in $DETECTED_SERVERS; do
    IFS=':'
    set -- $server_info
    server_name="$1"
    minecraft_version="$2"
    fabric_version="$3"
    server_type="$4"
    data_path="$5"
    
    echo "🎯 Generating pack for: $server_name"
    create_mod_pack "$server_name" "$data_path" "$minecraft_version" "$fabric_version" "$server_type"
    IFS=','
done

# Generate dynamic index page
generate_index_page() {
    local server_count=0
    local servers_html=""
    local page_title="Minecraft Servers"
    
    # Count servers and generate HTML sections
    IFS=','
    for server_info in $DETECTED_SERVERS; do
        IFS=':'
        set -- $server_info
        server_name="$1"
        minecraft_version="$2"
        fabric_version="$3"
        server_type="$4"
        
        server_count=$((server_count + 1))
        
        # Determine server description based on name
        case "$server_name" in
            "cobblemon") description="Pokemon-themed Minecraft adventure!" ;;
            "dinoworld") description="Jurassic World adventure with dinosaurs!" ;;
            "bettermc") description="Enhanced Minecraft experience!" ;;
            *) description="Modded Minecraft server" ;;
        esac
        
        # Generate server section HTML
        servers_html="$servers_html
        <div class=\"server-section\">
            <h2>$server_name Server</h2>
            <p>$description</p>
            <p><small>Minecraft $minecraft_version • $server_type</small></p>
            <a href=\"$server_name.zip\" class=\"download\">Basic Mod Pack</a>
            <a href=\"direct-executable/$server_name-DIRECT/\" class=\"download\">Direct Launcher</a>
        </div>"
        
        IFS=','
    done
    
    # Set page title for single server
    if [ "$server_count" -eq 1 ]; then
        first_server=$(echo "$DETECTED_SERVERS" | cut -d',' -f1 | cut -d':' -f1)
        page_title="$first_server Server"
    fi
    
    # Generate complete HTML
    cat > /output/index.html << EOF
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>$page_title</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 800px; margin: 50px auto; padding: 20px; background: #1a1a1a; color: #fff; }
        .header { text-align: center; margin-bottom: 40px; }
        .server-section { background: #333; padding: 20px; margin: 20px 0; border-radius: 8px; text-align: center; }
        .download { background: #2196F3; color: white; padding: 15px 30px; text-decoration: none; border-radius: 8px; display: inline-block; font-size: 16px; font-weight: bold; margin: 10px; }
        .download:hover { background: #1976D2; }
        .instructions { background: #333; padding: 20px; border-radius: 8px; margin: 20px 0; }
        .step { margin: 15px 0; padding: 10px; background: #444; border-radius: 4px; }
    </style>
</head>
<body>
    <div class="header">
        <h1>$page_title</h1>
        <p>Easy mod pack downloads for all available servers</p>
    </div>
    
    $servers_html
    
    <div class="instructions">
        <h3>Quick Setup Options:</h3>
        <div class="step"><strong>Basic Mod Pack:</strong> Download the .zip file and install mods manually to your Minecraft instance</div>
        <div class="step"><strong>Direct Launcher:</strong> Download direct-executable folder with auto-launcher scripts</div>
        <div class="step">For direct launcher: Extract and run the appropriate script for your OS</div>
        <div class="step">Server Address: <code>localhost:25565</code> (if running locally)</div>
    </div>
    
    <div class="instructions">
        <h3>Requirements:</h3>
        <ul>
            <li>Minecraft Java Edition</li>
            <li>Java 17+ (<a href="https://adoptium.net/" style="color: #2196F3;">download here</a>)</li>
            <li>Appropriate Fabric/Forge loader (see server details)</li>
        </ul>
    </div>
</body>
</html>
EOF
}

# Generate the index page
generate_index_page

echo "All mod packs generated successfully!"
echo "Access them at: http://your-server-ip:8080"