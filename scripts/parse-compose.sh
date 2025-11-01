#!/bin/sh

# Script to parse docker-compose.yml and extract server configurations
set -e

# Function to parse docker-compose.yml for server configurations
parse_compose_file() {
    local compose_file="/docker-compose.yml"
    
    if [ ! -f "$compose_file" ]; then
        echo "❌ docker-compose.yml not found at $compose_file"
        return 1
    fi
    
    echo "📋 Parsing docker-compose.yml for server configurations..."
    
    # Extract service names that are minecraft servers (exclude utility services)
    local servers=""
    
    # Use awk to parse the YAML and extract server info
    awk '
    BEGIN { 
        in_service = 0
        service_name = ""
        minecraft_version = ""
        fabric_version = ""
        server_type = ""
        data_volume = ""
        profile = ""
    }
    
    # Match service definitions
    /^  [a-zA-Z0-9-]+:$/ {
        # Save previous service if it was a minecraft server
        if (in_service && service_name != "" && data_volume != "" && (minecraft_version != "" || server_type != "")) {
            if (service_name != "mod-distribution" && service_name != "pack-generator") {
                printf "%s:%s:%s:%s:%s:%s\n", service_name, minecraft_version, fabric_version, server_type, data_volume, profile
            }
        }
        
        # Reset for new service
        service_name = $1
        gsub(/:$/, "", service_name)
        gsub(/^  /, "", service_name)
        in_service = 1
        minecraft_version = ""
        fabric_version = ""
        server_type = ""
        data_volume = ""
        profile = ""
    }
    
    # Extract profiles
    /^    profiles:$/ { next }
    /^      - / && in_service {
        profile = $2
        gsub(/^- /, "", profile)
    }
    
    # Extract environment variables
    /^    environment:$/ { next }
    /^      VERSION:/ { 
        minecraft_version = $2
        gsub(/["\047]/, "", minecraft_version)
    }
    /^      FABRIC_LOADER_VERSION:/ { 
        fabric_version = $2
        gsub(/["\047]/, "", fabric_version)
    }
    /^      TYPE:/ { 
        server_type = $2
        gsub(/["\047]/, "", server_type)
        server_type = tolower(server_type)
    }
    
    # Extract volume mounts to determine data directory
    /^    volumes:$/ { next }
    /^      - "\.\/.*:\/data"$/ {
        data_volume = $2
        gsub(/^"\.\//, "", data_volume)
        gsub(/:\/data"$/, "", data_volume)
        # All servers now use ./data which gets mounted as /server-data in pack-generator
        data_volume = "/server-data"
    }
    
    END {
        # Handle last service
        if (in_service && service_name != "" && data_volume != "" && (minecraft_version != "" || server_type != "")) {
            if (service_name != "mod-distribution" && service_name != "pack-generator") {
                printf "%s:%s:%s:%s:%s:%s\n", service_name, minecraft_version, fabric_version, server_type, data_volume, profile
            }
        }
    }
    ' "$compose_file"
}

# Function to detect which servers are actually running and have data
detect_active_servers() {
    local all_servers="$1"
    local active_servers=""
    
    if [ -z "$all_servers" ]; then
        echo "❌ No servers found in docker-compose.yml"
        return 1
    fi
    
    echo "🔍 Checking which servers are active with mods..."
    
    # Check each server to see if it has data
    echo "$all_servers" | while IFS= read -r server_line; do
        if [ -n "$server_line" ]; then
            IFS=':'
            set -- $server_line
            server_name="$1"
            minecraft_version="$2"
            fabric_version="$3"
            server_type="$4"
            data_volume="$5"
            profile="$6"
            
            # Check if this server has mods directory
            if [ -d "$data_volume" ] && [ -d "$data_volume/mods" ] && [ "$(ls -A "$data_volume/mods" 2>/dev/null)" ]; then
                echo "✅ Found active server: $server_name"
                echo "  📋 Profile: $profile"
                echo "  📋 Minecraft: $minecraft_version"
                echo "  📋 Type: $server_type"
                if [ -n "$fabric_version" ]; then
                    echo "  📋 Fabric: $fabric_version"
                fi
                echo "  📋 Data: $data_volume"
                
                # Add to active servers list
                if [ -z "$active_servers" ]; then
                    active_servers="$server_name:$minecraft_version:$fabric_version:$server_type:$data_volume"
                else
                    active_servers="$active_servers,$server_name:$minecraft_version:$fabric_version:$server_type:$data_volume"
                fi
            else
                echo "⏳ Server $server_name not ready (no mods found in $data_volume)"
            fi
        fi
    done > /tmp/server_detection.log
    
    # Show the detection log
    cat /tmp/server_detection.log
    
    # Extract just the active servers from the log
    grep "^✅" /tmp/server_detection.log | wc -l | xargs printf "Found %d active server(s)\n"
    
    # Return the servers that were found (this is a bit complex in shell, so we'll use a file)
    grep -A5 "^✅" /tmp/server_detection.log | grep "📋" | \
    awk '/Profile:/ {profile=$3} /Minecraft:/ {mc=$3} /Type:/ {type=$3} /Fabric:/ {fabric=$3} /Data:/ {data=$3; if(fabric) printf "%s:%s:%s:%s:%s,", substr(profile,1), mc, fabric, type, data; else printf "%s:%s::%s:%s,", substr(profile,1), mc, type, data}' | \
    sed 's/,$//'
}

# Main execution
echo "🔍 Scanning docker-compose.yml for Minecraft servers..."

# Parse all servers from compose file
ALL_SERVERS=$(parse_compose_file)

if [ -z "$ALL_SERVERS" ]; then
    echo "❌ No Minecraft servers found in docker-compose.yml"
    exit 1
fi

echo "📋 Found servers in docker-compose.yml:"
echo "$ALL_SERVERS" | while IFS=':' read -r name mc_ver fabric_ver type data_vol profile; do
    echo "  - $name (Profile: $profile, MC: $mc_ver, Type: $type)"
done

echo ""

# Detect which ones are active
ACTIVE_SERVERS=$(detect_active_servers "$ALL_SERVERS")

if [ -z "$ACTIVE_SERVERS" ]; then
    echo "❌ No active servers found with mods downloaded"
    echo "💡 Make sure to start a server first and let it download mods"
    exit 1
fi

# Export for other scripts
export DETECTED_SERVERS="$ACTIVE_SERVERS"
echo "✅ Active servers ready for mod pack generation"
echo ""