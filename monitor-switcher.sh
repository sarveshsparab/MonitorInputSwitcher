#!/bin/bash

# ============================================================================
# MONITOR CONFIGURATION - Edit this section for your setup
# ============================================================================

# Define your monitor configurations here
# Each configuration is an array of "MONITOR_NUMBER:INPUT_SOURCE" pairs
# Add as many monitors as you need

# Configuration 1: Work setup
CONFIG_1=(
    "1:hdmi1"    # Monitor 1 -> HDMI 1
    "2:usbc"     # Monitor 2 -> USB-C
)

# Configuration 2: Personal setup
CONFIG_2=(
    "1:dp1"      # Monitor 1 -> DisplayPort 1
    "2:dp1"      # Monitor 2 -> DisplayPort 1
)

# State file to track current configuration
STATE_FILE="${HOME}/.monitor_toggle_state"

# ============================================================================
# INPUT SOURCE DEFINITIONS - Standard DDC/CI codes
# ============================================================================

declare -A INPUT_SOURCES=(
    ["dp1"]="0x0f"
    ["dp2"]="0x10"
    ["hdmi1"]="0x11"
    ["hdmi2"]="0x12"
    ["usbc"]="0x1a"
    ["dvi"]="0x0d"
)

declare -A INPUT_NAMES=(
    ["0x0f"]="DisplayPort 1"
    ["0x10"]="DisplayPort 2"
    ["0x11"]="HDMI 1"
    ["0x12"]="HDMI 2"
    ["0x1a"]="USB-C"
    ["0x0d"]="DVI"
)

# ============================================================================
# COLOR CODES
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

check_dependencies() {
    if ! command -v ddcutil &> /dev/null; then
        echo -e "${RED}Error: ddcutil is not installed${NC}"
        echo "Install it with: sudo apt install ddcutil"
        exit 1
    fi

    if ! ddcutil detect &>/dev/null; then
        echo -e "${RED}Error: Cannot detect monitors. You may need to:${NC}"
        echo "1. Add your user to the i2c group: sudo usermod -a -G i2c \$USER"
        echo "2. Load the i2c-dev module: sudo modprobe i2c-dev"
        echo "3. Make it permanent: echo 'i2c-dev' | sudo tee /etc/modules-load.d/i2c-dev.conf"
        echo "4. Log out and back in for group changes to take effect"
        exit 1
    fi
}

switch_input() {
    local display=$1
    local input_code=$2
    local input_name=$3
    
    echo -e "${YELLOW}Switching display $display to $input_name...${NC}"
    
    if ddcutil setvcp 60 $input_code --display $display 2>/dev/null; then
        echo -e "${GREEN}✓ Display $display switched to $input_name${NC}"
        return 0
    else
        echo -e "${RED}✗ Failed to switch display $display${NC}"
        return 1
    fi
}

get_input_name_from_code() {
    local code=$1
    for key in "${!INPUT_SOURCES[@]}"; do
        if [ "${INPUT_SOURCES[$key]}" = "$code" ]; then
            echo "$key"
            return
        fi
    done
    echo "unknown"
}

# ============================================================================
# COMMAND FUNCTIONS
# ============================================================================

show_help() {
    cat << EOF
Monitor Input Switcher - Control multiple monitors via DDC/CI

Usage: $0 [OPTION]

Options:
    --toggle                    Toggle between configured monitor setups
    --show                      Show current input source for all monitors
    --monitor <num> <source>    Switch specific monitor to input source
    --help                      Display this help message

Available Input Sources:
    dp1      DisplayPort 1
    dp2      DisplayPort 2
    hdmi1    HDMI 1
    hdmi2    HDMI 2
    usbc     USB-C / DisplayPort over USB-C
    dvi      DVI

Examples:
    $0 --toggle                 # Toggle between Config 1 and Config 2
    $0 --show                   # Show current state of all monitors
    $0 --monitor 1 hdmi1        # Switch monitor 1 to HDMI 1
    $0 --monitor 2 dp1          # Switch monitor 2 to DisplayPort 1

Configuration:
    Edit the CONFIG_1 and CONFIG_2 arrays at the top of this script
    to define your monitor configurations. You can add more monitors
    by adding more entries to each configuration array.

    Example for 3 monitors:
        CONFIG_1=(
            "1:hdmi1"
            "2:usbc"
            "3:dp1"
        )

EOF
}

show_current_state() {
    check_dependencies
    
    echo -e "${CYAN}=== Current Monitor Configuration ===${NC}\n"
    
    # Get all display numbers
    DISPLAYS=$(ddcutil detect --brief 2>/dev/null | grep "^Display" | awk '{print $2}')
    
    if [ -z "$DISPLAYS" ]; then
        echo -e "${RED}No displays detected${NC}"
        exit 1
    fi
    
    for display in $DISPLAYS; do
        # Get current input source
        OUTPUT=$(ddcutil getvcp 60 --display $display 2>/dev/null)
        
        if [ $? -eq 0 ]; then
            # Extract the current value (e.g., "VCP code 0x60: current value = 0x11")
            CURRENT_VALUE=$(echo "$OUTPUT" | grep -oP "current value\s*=\s*\K0x[0-9a-fA-F]+")
            
            if [ -n "$CURRENT_VALUE" ]; then
                INPUT_NAME="${INPUT_NAMES[$CURRENT_VALUE]}"
                if [ -z "$INPUT_NAME" ]; then
                    INPUT_NAME="Unknown ($CURRENT_VALUE)"
                fi
                echo -e "${GREEN}Monitor $display:${NC} $INPUT_NAME"
            else
                echo -e "${YELLOW}Monitor $display:${NC} Unable to read current value"
            fi
        else
            echo -e "${RED}Monitor $display:${NC} Failed to query"
        fi
    done
    
    # Show current toggle state
    echo ""
    if [ -f "$STATE_FILE" ]; then
        CURRENT_STATE=$(cat "$STATE_FILE")
        if [ "$CURRENT_STATE" = "1" ]; then
            echo -e "${BLUE}Toggle State:${NC} Configuration 2 is active (next toggle → Configuration 1)"
        else
            echo -e "${BLUE}Toggle State:${NC} Configuration 1 is active (next toggle → Configuration 2)"
        fi
    else
        echo -e "${BLUE}Toggle State:${NC} Not set (next toggle → Configuration 1)"
    fi
}

toggle_configuration() {
    check_dependencies
    
    # Read current state (default to 1 if file doesn't exist)
    if [ -f "$STATE_FILE" ]; then
        CURRENT_STATE=$(cat "$STATE_FILE")
    else
        CURRENT_STATE=1
    fi
    
    if [ "$CURRENT_STATE" = "1" ]; then
        echo -e "${BLUE}=== Switching to Configuration 1 ===${NC}\n"
        
        for entry in "${CONFIG_1[@]}"; do
            MONITOR="${entry%%:*}"
            INPUT="${entry##*:}"
            
            if [ -z "${INPUT_SOURCES[$INPUT]}" ]; then
                echo -e "${RED}Error: Invalid input source '$INPUT' for monitor $MONITOR${NC}"
                continue
            fi
            
            INPUT_CODE="${INPUT_SOURCES[$INPUT]}"
            INPUT_LABEL="${INPUT_NAMES[$INPUT_CODE]}"
            
            switch_input "$MONITOR" "$INPUT_CODE" "$INPUT_LABEL"
            sleep 0.5
        done
        
        echo "2" > "$STATE_FILE"
        echo -e "\n${GREEN}Configuration 1 activated${NC}"
    else
        echo -e "${BLUE}=== Switching to Configuration 2 ===${NC}\n"
        
        for entry in "${CONFIG_2[@]}"; do
            MONITOR="${entry%%:*}"
            INPUT="${entry##*:}"
            
            if [ -z "${INPUT_SOURCES[$INPUT]}" ]; then
                echo -e "${RED}Error: Invalid input source '$INPUT' for monitor $MONITOR${NC}"
                continue
            fi
            
            INPUT_CODE="${INPUT_SOURCES[$INPUT]}"
            INPUT_LABEL="${INPUT_NAMES[$INPUT_CODE]}"
            
            switch_input "$MONITOR" "$INPUT_CODE" "$INPUT_LABEL"
            sleep 0.5
        done
        
        echo "1" > "$STATE_FILE"
        echo -e "\n${GREEN}Configuration 2 activated${NC}"
    fi
}

switch_single_monitor() {
    local monitor_num=$1
    local input_source=$2
    
    if [ -z "$monitor_num" ] || [ -z "$input_source" ]; then
        echo -e "${RED}Error: Both monitor number and input source are required${NC}"
        echo "Usage: $0 --monitor <num> <source>"
        exit 1
    fi
    
    check_dependencies
    
    if [ -z "${INPUT_SOURCES[$input_source]}" ]; then
        echo -e "${RED}Error: Invalid input source '$input_source'${NC}"
        echo "Valid sources: ${!INPUT_SOURCES[@]}"
        exit 1
    fi
    
    INPUT_CODE="${INPUT_SOURCES[$input_source]}"
    INPUT_LABEL="${INPUT_NAMES[$INPUT_CODE]}"
    
    switch_input "$monitor_num" "$INPUT_CODE" "$INPUT_LABEL"
}

# ============================================================================
# MAIN SCRIPT
# ============================================================================

if [ $# -eq 0 ]; then
    show_help
    exit 0
fi

case "$1" in
    --help|-h)
        show_help
        ;;
    --show|-s)
        show_current_state
        ;;
    --toggle|-t)
        toggle_configuration
        ;;
    --monitor|-m)
        shift
        switch_single_monitor "$1" "$2"
        ;;
    *)
        echo -e "${RED}Error: Unknown option '$1'${NC}\n"
        show_help
        exit 1
        ;;
esac
