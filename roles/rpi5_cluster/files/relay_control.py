#!/usr/bin/python3

import gpiod
from gpiod.line import Direction, Value
import argparse
import time

# Define GPIO chip and relay pin mappings
CHIP_NAME = "gpiochip0"  # Adjust if your relays are connected to a different GPIO chip
RELAY_PINS = {
    "1": 7,
    "2": 6,
    "3": 5,
    "4": 8
}

def control_relay(relay_name, duration):
    # Check if the relay name is valid
    if relay_name not in RELAY_PINS:
        print(f"Error: Invalid relay name '{relay_name}'. Valid options are: {', '.join(RELAY_PINS.keys())}")
        return 1

    # Get the GPIO pin for the specified relay
    pin = RELAY_PINS[relay_name]

    # Open the GPIO chip and request the line
    control_line = gpiod.request_lines('/dev/gpiochip0', consumer="RelayControl", config={
            pin: gpiod.LineSettings(
                direction=Direction.OUTPUT, output_value=Value.ACTIVE
            )
        },
    )

    try:
        print(f"Activating relay {relay_name} - Switching to NO for {duration} seconds...")
        control_line.set_value(pin, Value.INACTIVE) # Turn the relay on - rPi off
        time.sleep(duration)  # Wait for the specified duration
        print(f"Deactivating relay {relay_name} - Switching to NC.")
        control_line.set_value(pin, Value.ACTIVE) # Turn the relay off
    finally:
        control_line.release()  # Release the GPIO line

    return 0

def main():
    # Set up argument parsing
    parser = argparse.ArgumentParser(description="Control a specific port on a 4-port relay module.")

    # Add arguments for relay (-r) and duration (-d)
    parser.add_argument("-r", "--relay", required=True, choices=RELAY_PINS.keys(),
                        help="The name of the relay to switch (e.g., '1', '2', '3', '4').")
    parser.add_argument("-d", "--duration", type=float, default=3.0,
                        help="Duration (in seconds) to keep the relay ON (default: 3 seconds).")

    args = parser.parse_args()

    # Control the specified relay
    exit_code = control_relay(args.relay, args.duration)
    exit(exit_code)

if __name__ == "__main__":
    main()

