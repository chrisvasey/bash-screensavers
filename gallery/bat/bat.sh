#!/usr/bin/env bash

#~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-
# BAT - Multiple bats flying toward you (optimized for speed)
#~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-~-

# --- Configuration ---
NUM_BATS=8
SLEEP_TIME=0.05
COLORS=($'\e[31m' $'\e[32m' $'\e[33m' $'\e[34m' $'\e[35m' $'\e[36m' $'\e[97m')

# Bat representations at different depths (sizes)
BAT_CHARS=(
    "."          # depth 0-5: far away
    "^"          # depth 6-10
    "-^-"        # depth 11-15
    "\\^o^/"     # depth 16-20
    "~\\^o^/~"   # depth 21-25
    "^~\\o/~^"   # depth 26-30
)

_cleanup_and_exit() { # handler for SIGINT (Ctrl‑C)
  tput cnorm # show cursor
  tput sgr0 # restore screen
  echo
  exit 0
}

trap _cleanup_and_exit SIGINT # Ctrl‑C

#
# Get bat character based on depth
#
get_bat_char() {
    local depth=$1
    local index=$((depth / 5))
    if (( index >= ${#BAT_CHARS[@]} )); then
        index=$((${#BAT_CHARS[@]} - 1))
    fi
    echo "${BAT_CHARS[$index]}"
}

#
# Get bat width based on depth
#
get_bat_width() {
    local depth=$1
    local index=$((depth / 5))
    if (( index >= ${#BAT_CHARS[@]} )); then
        index=$((${#BAT_CHARS[@]} - 1))
    fi
    echo "${#BAT_CHARS[$index]}"
}

#
# Main animation loop
#
animate() {
    tput setab 0 # black background
    clear
    tput civis # Hide cursor

    local width
    width=$(tput cols)
    local height
    height=$(tput lines)

    # Initialize bats
    local -a pos_x
    local -a pos_y
    local -a depth
    local -a drift_x
    local -a drift_y
    local -a colors
    local -a old_chars

    for ((i=0; i<NUM_BATS; i++)); do
        pos_x[$i]=$((RANDOM % width))
        pos_y[$i]=$((RANDOM % height))
        depth[$i]=$((RANDOM % 10)) # Start at various depths
        # Slight drift as they approach
        drift_x[$i]=$((RANDOM % 3 - 1)) # -1, 0, or 1
        drift_y[$i]=$((RANDOM % 3 - 1))
        colors[$i]=${COLORS[$((RANDOM % ${#COLORS[@]}))]}
        old_chars[$i]=""
    done

    while true; do
        local frame_buffer=""

        for ((i=0; i<NUM_BATS; i++)); do
            # Clear old position
            if [[ -n "${old_chars[$i]}" ]]; then
                local old_width=${#old_chars[$i]}
                local old_x=$((${pos_x[$i]} - old_width / 2))
                for ((j=0; j<old_width; j++)); do
                    local clear_x=$((old_x + j))
                    if (( clear_x >= 0 && clear_x < width && ${pos_y[$i]} >= 0 && ${pos_y[$i]} < height )); then
                        frame_buffer+="\e[$((${pos_y[$i]} + 1));$((clear_x + 1))H "
                    fi
                done
            fi

            # Update depth (bat flying toward viewer)
            depth[$i]=$((${depth[$i]} + 1))

            # Reset bat when it gets too close
            if (( ${depth[$i]} > 35 )); then
                depth[$i]=0
                pos_x[$i]=$((RANDOM % width))
                pos_y[$i]=$((RANDOM % height))
                drift_x[$i]=$((RANDOM % 3 - 1))
                drift_y[$i]=$((RANDOM % 3 - 1))
                colors[$i]=${COLORS[$((RANDOM % ${#COLORS[@]}))]}
            fi

            # Apply drift (slight horizontal/vertical movement)
            pos_x[$i]=$((${pos_x[$i]} + ${drift_x[$i]}))
            pos_y[$i]=$((${pos_y[$i]} + ${drift_y[$i]}))

            # Keep within bounds
            if (( ${pos_x[$i]} < 0 )); then
                pos_x[$i]=0
                drift_x[$i]=$((drift_x[$i] * -1))
            fi
            if (( ${pos_x[$i]} >= width )); then
                pos_x[$i]=$((width - 1))
                drift_x[$i]=$((drift_x[$i] * -1))
            fi
            if (( ${pos_y[$i]} < 0 )); then
                pos_y[$i]=0
                drift_y[$i]=$((drift_y[$i] * -1))
            fi
            if (( ${pos_y[$i]} >= height )); then
                pos_y[$i]=$((height - 1))
                drift_y[$i]=$((drift_y[$i] * -1))
            fi

            # Get bat character for current depth
            local bat_char
            bat_char=$(get_bat_char ${depth[$i]})
            old_chars[$i]="$bat_char"

            # Center the bat character at position
            local bat_width=${#bat_char}
            local draw_x=$((${pos_x[$i]} - bat_width / 2))

            # Draw bat
            if (( draw_x >= 0 && draw_x + bat_width <= width && ${pos_y[$i]} >= 0 && ${pos_y[$i]} < height )); then
                frame_buffer+="\e[$((${pos_y[$i]} + 1));$((draw_x + 1))H${colors[$i]}${bat_char}"
            fi
        done

        # Print the entire frame at once
        printf '%b' "$frame_buffer"
        sleep $SLEEP_TIME
    done
}

# --- Let the bats fly ---
animate
