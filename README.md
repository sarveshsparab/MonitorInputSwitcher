# Monitor Input Switcher

Control multiple monitor input sources using keyboard shortcuts on Ubuntu for Dell monitors (and other DDC/CI compatible monitors).

## Features

- **Toggle Mode**: Instantly switch between two preset multi-monitor configurations
- **Show Current State**: Display what input each monitor is currently using
- **Individual Control**: Switch specific monitors to specific inputs
- **Easy Configuration**: Edit monitor configs at the top of the script
- **Scalable**: Works with 2, 3, 4+ monitors

## Prerequisites

### Install ddcutil
```bash
sudo apt update
sudo apt install ddcutil
```

### Setup Permissions
```bash
# Add your user to the i2c group
sudo usermod -a -G i2c $USER

# Load the i2c-dev kernel module
sudo modprobe i2c-dev

# Make it load automatically on boot
echo 'i2c-dev' | sudo tee /etc/modules-load.d/i2c-dev.conf

# Log out and back in for group changes to take effect
```

## Installation

```bash
chmod +x monitor-switcher.sh
```

Optional: Install globally
```bash
sudo cp monitor-switcher.sh /usr/local/bin/monitor-switcher
```

## Configuration

Edit the configuration section at the top of `monitor-switcher.sh`:

```bash
# Configuration 1: Work laptop setup
CONFIG_1=(
    "1:hdmi1"    # Monitor 1 -> HDMI 1
    "2:usbc"     # Monitor 2 -> USB-C
)

# Configuration 2: Personal PC setup
CONFIG_2=(
    "1:dp1"      # Monitor 1 -> DisplayPort 1
    "2:dp1"      # Monitor 2 -> DisplayPort 1
)
```

### Adding More Monitors

Simply add more entries to each configuration:

```bash
# Triple monitor setup
CONFIG_1=(
    "1:hdmi1"
    "2:hdmi2"
    "3:usbc"
)

CONFIG_2=(
    "1:dp1"
    "2:dp1"
    "3:dp1"
)

# Quad monitor setup
CONFIG_1=(
    "1:hdmi1"
    "2:hdmi2"
    "3:usbc"
    "4:dp2"
)

CONFIG_2=(
    "1:dp1"
    "2:dp1"
    "3:dp1"
    "4:dp1"
)
```

## Usage

### Toggle Between Configurations
```bash
./monitor-switcher.sh --toggle
```

Switches all monitors between CONFIG_1 and CONFIG_2. Perfect for switching between different computers (e.g., work laptop ↔ personal PC).

### Show Current Monitor State
```bash
./monitor-switcher.sh --show
```

Displays what input source each monitor is currently using and which configuration is active.

### Switch Individual Monitor
```bash
# Switch monitor 1 to HDMI 1
./monitor-switcher.sh --monitor 1 hdmi1

# Switch monitor 2 to DisplayPort 1
./monitor-switcher.sh --monitor 2 dp1

# Switch monitor 3 to USB-C
./monitor-switcher.sh --monitor 3 usbc
```

### Get Help
```bash
./monitor-switcher.sh --help
```

## Available Input Sources

- `dp1` - DisplayPort 1
- `dp2` - DisplayPort 2
- `hdmi1` - HDMI 1
- `hdmi2` - HDMI 2
- `usbc` - USB-C / DisplayPort over USB-C
- `dvi` - DVI

## Keyboard Shortcuts

### GNOME (Ubuntu Default)

1. Open **Settings** → **Keyboard** → **Keyboard Shortcuts** → **Custom Shortcuts**

2. Add shortcuts:

   **Toggle between configurations:**
   - Name: `Toggle Monitor Inputs`
   - Command: `/path/to/monitor-switcher.sh --toggle`
   - Shortcut: `Ctrl+Alt+T`

   **Show current state:**
   - Name: `Show Monitor State`
   - Command: `/path/to/monitor-switcher.sh --show`
   - Shortcut: `Ctrl+Alt+S`

   **Individual monitor controls:**
   - Name: `Monitor 1 to HDMI`
   - Command: `/path/to/monitor-switcher.sh --monitor 1 hdmi1`
   - Shortcut: `Ctrl+Alt+1`

### Using xbindkeys

```bash
sudo apt install xbindkeys
xbindkeys --defaults > ~/.xbindkeysrc
```

Edit `~/.xbindkeysrc`:
```
# Toggle monitor configurations
"/path/to/monitor-switcher.sh --toggle"
  Control+Alt+t

# Show current state
"/path/to/monitor-switcher.sh --show"
  Control+Alt+s

# Monitor 1 to HDMI 1
"/path/to/monitor-switcher.sh --monitor 1 hdmi1"
  Control+Alt+1

# Monitor 2 to DP1
"/path/to/monitor-switcher.sh --monitor 2 dp1"
  Control+Alt+2
```

Start xbindkeys:
```bash
xbindkeys
```

## Detect Your Monitors

```bash
ddcutil detect
```

This shows all detected monitors and their display numbers (use these in the CONFIG arrays).

## Use Cases

- **Work from Home**: Toggle between work laptop (USB-C) and personal PC (DisplayPort) with one keypress
- **Gaming Setup**: Switch between gaming PC and console inputs
- **Multi-Computer Desk**: Control which computer is displayed on each monitor
- **KVM Alternative**: Software-based monitor switching without hardware KVM
- **Flexible Workflows**: Different configs for coding, gaming, video editing, etc.

## Troubleshooting

### No displays detected
- Verify i2c group membership: `groups | grep i2c`
- Load kernel module: `sudo modprobe i2c-dev`
- Check if monitors support DDC/CI (most modern monitors do)
- Enable DDC/CI in monitor's OSD menu if disabled

### Permission denied
- Check i2c device permissions: `ls -l /dev/i2c-*`
- Re-login after adding user to i2c group

### Monitor doesn't switch
- Verify input codes: `ddcutil getvcp 60 --display 1`
- Manually switch input and check code: `ddcutil getvcp 60`
- Some monitors use different codes - update `INPUT_SOURCES` in the script

### Slow switching
- Normal behavior with DDC/CI (1-2 seconds per monitor)
- Script includes delays between monitors for stability

## Advanced Configuration

### Custom Input Codes

If your monitor uses different codes:

1. Manually switch to the input on your monitor
2. Run: `ddcutil getvcp 60 --display 1`
3. Note the value (e.g., `current value = 0x11`)
4. Edit the `INPUT_SOURCES` array in `monitor-switcher.sh`:

```bash
declare -A INPUT_SOURCES=(
    ["custom1"]="0x1b"  # Your custom code
    ["dp1"]="0x0f"
    # ... etc
)
```

### Multiple Toggle Configurations

Create additional scripts for different scenarios:
- `work-toggle.sh` - Toggle between work setups
- `gaming-toggle.sh` - Toggle between gaming and desktop
- `presentation-toggle.sh` - Toggle for presentations

## License

MIT License - Feel free to modify and distribute
