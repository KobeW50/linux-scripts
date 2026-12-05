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


battery_threshold_met() {
    threshold="$1"
    battery_percentage=$(upower --show-info "$battery" | awk '/percentage:/ {print $2}')
    battery_percentage="${battery_percentage%\%}" # Remove trailing '%'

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

    charging_state=$(upower --show-info "$battery" | awk '/state:/ {print $2}')
    
    if [[ "$charging_state" == "fully-charged" || "$charging_state" == "pending-charge" ]]; then
        charging_state="charging"
    elif [[ "$charging_state" == "pending-discharge" ]]; then
        charging_state="discharging"
    fi

    desired_mode="$ppd_mode"

    if [[ "$charging_state" == "discharging" ]]; then
        
        if battery_threshold_met "$THRESHOLD_FOR_BALANCED_MODE_WHILE_DISCHARGING"; then
            desired_mode="balanced"
        else
            desired_mode="power-saver"
        fi

    elif [[ "$charging_state" == "charging" && "$performance_mode_available" -eq 0 ]] && battery_threshold_met "$THRESHOLD_FOR_PERFORMANCE_MODE_WHILE_CHARGING"; then

        desired_mode="performance"

    elif [[ "$charging_state" == "charging" ]] && battery_threshold_met "$THRESHOLD_FOR_BALANCED_MODE_WHILE_CHARGING"; then

        desired_mode="balanced"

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
