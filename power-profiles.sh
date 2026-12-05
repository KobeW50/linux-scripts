#!/usr/bin/env bash

# The battery percentage above which 'balanced' mode is used while discharging.
# Set this to '101' to always use 'power-saver' mode while discharging.
# Set this to '0' to always use 'balanced' mode while discharging.
THRESHOLD_FOR_BALANCED_MODE_WHILE_DISCHARGING=30

# The battery percentage above which 'balanced' mode is used while charging.
# MUST be lower than 'THRESHOLD_FOR_PERFORMANCE_MODE_WHILE_CHARGING'.
# Set this to '0' to never use 'power-saver' mode while charging.
THRESHOLD_FOR_BALANCED_MODE_WHILE_CHARGING=0

# The battery percentage above which 'performance' mode is used (if available) while charging.
# MUST be higher than 'THRESHOLD_FOR_BALANCED_MODE_WHILE_CHARGING'.
# Set this to '1' and 'THRESHOLD_FOR_BALANCED_MODE_WHILE_CHARGING' to '0' to always use 'performance' mode while charging.
# Set this to '100' to never use 'performance' mode while charging.
THRESHOLD_FOR_PERFORMANCE_MODE_WHILE_CHARGING=5

# Note that 'performance' mode isn't available on all devices. Run 'powerprofilesctl list' to see the available modes for the device.
# If 'performance' mode isn't available on the device, this script will (hopefully) only use 'balanced' and 'power-saver' mode without issues.

# How frequently, in seconds, this script should check the battery percentage and charging/discharging state.
SLEEP_INTERVAL=10


check_dependencies() {
    for dependency in powerprofilesctl upower grep awk; do
        if ! command -v "$dependency" >/dev/null 2>&1; then
            exit 1
        fi
    done
}


test_charging_state() {

    case "$charging_state" in
        discharging|pending-discharge)              return 0 ;;
        charging|fully-charged|pending-charge)      return 1 ;;
        *)                                          return 2 ;;
    esac

}


battery_threshold_met() {
    threshold="$1"

    # Exit script if battery percentage isn't pure digits
    case $battery_percentage in 
        ''|*[!0-9]*)        exit 1 ;;
    esac

    if [ $battery_percentage -gt $threshold ]; then
        return 0
    else
        return 1
    fi
}


check_dependencies

if powerprofilesctl list | grep -q "performance"; then
    performance_mode_available=0
else
    performance_mode_available=1
fi

battery=$(upower --enumerate | awk '/battery_BAT/ {print; exit}')

if [ -z "$battery" ]; then
    exit 1
fi

ppd_mode=$(powerprofilesctl get)
last_used_mode="$ppd_mode"

# TODO: Prompt user with YAD if user changes charging state after manually changing mode

while [[ "$last_used_mode" == "$ppd_mode" ]]; do # Exit loop if mode is manually changed

    desired_mode="$ppd_mode"

    # Store battery % and charging state output from upower in variables
    read -r battery_percentage charging_state \
    <<<"$(upower --show-info "$battery" \
    | awk '/percentage:/ {gsub(/%/,"",$2); p=$2} /state:/ {s=$2} END {print p, s}')"
    
    test_charging_state
    status=$?

    if [[ "$status" == "0" ]]; then
        
        if battery_threshold_met "$THRESHOLD_FOR_BALANCED_MODE_WHILE_DISCHARGING"; then
            desired_mode="balanced"
        else
            desired_mode="power-saver"
        fi

    elif [[ "$status" == "1" ]]; then

        if battery_threshold_met "$THRESHOLD_FOR_PERFORMANCE_MODE_WHILE_CHARGING" \
           && [[ "$performance_mode_available" -eq 0 ]]; then
            
            desired_mode="performance"

        elif battery_threshold_met "$THRESHOLD_FOR_BALANCED_MODE_WHILE_CHARGING"; then
            
            desired_mode="balanced"

        else
            desired_mode="power-saver"
        fi

    else # Catch other potential charging states (ie: 'empty', 'unknown')

        desired_mode="balanced"
    fi


    if [[ "$ppd_mode" != "$desired_mode" ]]; then
        powerprofilesctl set "$desired_mode"
        last_used_mode="$desired_mode"
    fi

    sleep "$SLEEP_INTERVAL"
    ppd_mode=$(powerprofilesctl get)

done
