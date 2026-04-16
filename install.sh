#!/bin/bash
# install.sh — deploy .bashrc and .nanorc and install recommended packages
#
# Run with:  source ./install.sh
# (sourcing the script allows the final 'source ~/.bashrc' to apply to your
#  current session. Running it as ./install.sh will work but the shell changes
#  will only take effect after you open a new terminal.)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# ---------------------------------------------------------------------------
# Item definitions
# All items appear in the checkbox menu in the order listed here.
# Type "file" = copy from script dir to $HOME; type "pkg" = opkg install.
# ---------------------------------------------------------------------------

ITEMS=(.bashrc .nanorc nano geany screen rsync tmux mc htop python3-pip)

declare -A ITEM_TYPE
ITEM_TYPE[.bashrc]=file
ITEM_TYPE[.nanorc]=file
ITEM_TYPE[nano]=pkg
ITEM_TYPE[geany]=pkg
ITEM_TYPE[screen]=pkg
ITEM_TYPE[rsync]=pkg
ITEM_TYPE[tmux]=pkg
ITEM_TYPE[mc]=pkg
ITEM_TYPE[htop]=pkg
ITEM_TYPE[python3-pip]=pkg

declare -A ITEM_DESC
ITEM_DESC[.bashrc]="Locale, colour prompt, tab completion improvements, history search, and common aliases"
ITEM_DESC[.nanorc]="Line numbers, auto-indent, 4-space tabs, cursor position memory, and syntax highlighting"
ITEM_DESC[nano]="Terminal text editor with syntax highlighting and auto-indent"
ITEM_DESC[geany]="Lightweight graphical IDE with built-in terminal, pairs well with XFCE"
ITEM_DESC[screen]="Terminal multiplexer, keeps sessions alive after SSH disconnect"
ITEM_DESC[rsync]="Fast file sync, transfers only changed bytes over the network"
ITEM_DESC[tmux]="Modern multiplexer with split panes, windows, and persistent sessions"
ITEM_DESC[mc]="Midnight Commander — dual-pane terminal file manager"
ITEM_DESC[htop]="Interactive process and resource monitor with colour display"
ITEM_DESC[python3-pip]="Python package manager — install Python libraries directly on the cRIO"

# ---------------------------------------------------------------------------
# Pre-select items: deselect anything already up to date / already installed
# ---------------------------------------------------------------------------

declare -A SELECTED
for item in "${ITEMS[@]}"; do
    case "${ITEM_TYPE[$item]}" in
        file)
            src="$SCRIPT_DIR/$item"
            dest="$HOME/$item"
            if [ -f "$src" ] && [ -f "$dest" ] && cmp -s "$src" "$dest"; then
                SELECTED[$item]=0   # already up to date
            else
                SELECTED[$item]=1
            fi
            ;;
        pkg)
            if opkg list-installed 2>/dev/null | grep -q "^$item "; then
                SELECTED[$item]=0   # already installed
            else
                SELECTED[$item]=1
            fi
            ;;
    esac
done

# ---------------------------------------------------------------------------
# Checkbox menu
# ---------------------------------------------------------------------------

# Map display key to array index: keys 1-9 = items 0-8, key 0 = item 9
item_key() {
    local idx=$1
    if [ "$idx" -eq 9 ]; then echo "0"; else echo $((idx + 1)); fi
}

draw_menu() {
    clear
    echo ""
    echo "========================================"
    echo " Setup — Config Files and Packages"
    echo "========================================"
    echo ""
    echo " Press a number to toggle. Items already"
    echo " installed/up to date are pre-deselected."
    echo ""
    echo " --- Config files ---"
    echo ""

    local i=0
    for item in "${ITEMS[@]}"; do
        if [ "$i" -eq 2 ]; then
            echo ""
            echo " --- Packages ---"
            echo ""
        fi

        if [ "${SELECTED[$item]}" -eq 1 ]; then
            mark="[x]"
        else
            mark="[ ]"
        fi
        printf "  %s) %s %-10s — %s\n" "$(item_key $i)" "$mark" "$item" "${ITEM_DESC[$item]}"
        (( i++ ))
    done

    echo ""
    echo "  i + Enter — install selected"
    echo "  q + Enter — quit without changes"
    echo ""
}

# Restore terminal echo if the script exits unexpectedly mid-read
trap 'stty echo 2>/dev/null' EXIT INT TERM

num_items=${#ITEMS[@]}
while true; do
    draw_menu

    # Read a single keypress silently — no Enter needed for numbers
    read -sn1 key

    # Drain escape sequences (arrow keys send \033[A etc.) and ignore them
    if [[ "$key" == $'\x1b' ]]; then
        read -sn1 -t 0.1 _
        read -sn1 -t 0.1 _
        continue
    fi

    case "$key" in
        [1-9])
            idx=$((key - 1))
            item="${ITEMS[$idx]}"
            if [ "${SELECTED[$item]}" -eq 1 ]; then SELECTED[$item]=0; else SELECTED[$item]=1; fi
            ;;
        0)
            item="${ITEMS[9]}"
            if [ "${SELECTED[$item]}" -eq 1 ]; then SELECTED[$item]=0; else SELECTED[$item]=1; fi
            ;;
        i|I)
            printf "  Press Enter to install, or any other key to cancel: "
            read -sn1 confirm
            [[ "$confirm" == "" ]] && break
            ;;
        q|Q)
            printf "  Press Enter to quit, or any other key to cancel: "
            read -sn1 confirm
            if [[ "$confirm" == "" ]]; then
                echo ""
                echo "Quit — no changes made."
                trap - EXIT INT TERM
                return 0 2>/dev/null || exit 0
            fi
            ;;
    esac
done

# ---------------------------------------------------------------------------
# Deploy selected config files
# ---------------------------------------------------------------------------

FILES_INSTALLED=0
for item in "${ITEMS[@]}"; do
    [ "${ITEM_TYPE[$item]}" != "file" ] && continue
    [ "${SELECTED[$item]}"  -ne 1 ]    && continue

    src="$SCRIPT_DIR/$item"
    dest="$HOME/$item"
    backup="$dest.bak"

    if [ ! -f "$src" ]; then
        echo "SKIP  $item — source not found at $src"
        continue
    fi

    if [ -f "$dest" ]; then
        cp "$dest" "$backup"
        echo "BAK   $backup"
    fi

    cp "$src" "$dest"
    echo "OK    $dest"
    FILES_INSTALLED=1
done

# ---------------------------------------------------------------------------
# Install selected packages
# ---------------------------------------------------------------------------

TO_INSTALL=()
for item in "${ITEMS[@]}"; do
    [ "${ITEM_TYPE[$item]}" != "pkg" ] && continue
    [ "${SELECTED[$item]}"  -ne 1 ]   && continue
    TO_INSTALL+=("$item")
done

if [ ${#TO_INSTALL[@]} -gt 0 ]; then
    echo ""
    echo "Running: opkg install ${TO_INSTALL[*]}"
    echo ""
    opkg install "${TO_INSTALL[@]}"
fi

# ---------------------------------------------------------------------------
# Apply shell config to current session
# ---------------------------------------------------------------------------

trap - EXIT INT TERM
echo ""
if [ "$FILES_INSTALLED" -eq 1 ]; then
    # shellcheck disable=SC1090
    source "$HOME/.bashrc"
    echo "Shell configuration applied to current session."
else
    echo "No config files were changed — skipping source."
fi
