#!/usr/bin/env python3
"""
Power & Safe Shutdown CLI Simulator for HeadUnit OS (Rev B Carrier Board)
Simulates hardware power events:
  - VBUS power disconnect (triggers TLV3201 comparator active-low shutdown GPIO)
  - Engine starter crank transient voltage dips (tests 100ms RC debounce filter)
  - Low voltage battery warning states (< 11.8V)
"""

import sys
import time
import argparse

def print_banner():
    print("=" * 65)
    print("  HeadUnit OS — Power & Safe Shutdown Hardware Simulator")
    print("  Rev B Carrier Board (CH224K PD Sink + TLV3201 Comparator)")
    print("=" * 65)

def simulate_vbus_loss(holdoff_seconds=5):
    print(f"\n[EVENT] Simulating USB-C VBUS Disconnect...")
    print("  -> VBUS rail (+12V_PROT) dropped: 12.0V -> 0.0V")
    print("  -> TLV3201 Comparator output asserted LOW (GPIO power loss flag)")
    print("  -> Bulk Capacitor C1 (470uF) discharging (~320ms hold-up window)")
    print(f"  -> car-shutdown.service / shutdown_listener_carrier.py triggered ({holdoff_seconds}s holdoff)")
    
    for remaining in range(holdoff_seconds, 0, -1):
        print(f"  [COUNTDOWN] {remaining}s remaining before OS halt command (Ctrl+C to abort/reconnect)...")
        time.sleep(1)
        
    print("\n[HALT] Holdoff elapsed! Simulating execution of:")
    print("  -> 'sudo shutdown -h now'")
    print("  -> TPS22965 Load Switch cuts 5V rail after halt.")
    print("  -> System successfully and safely powered down.\n")

def simulate_crank_dip(dip_ms=400):
    print(f"\n[EVENT] Simulating Engine Starter Crank Voltage Dip...")
    print(f"  -> Alternator/battery voltage sags from 14.2V -> 8.8V for {dip_ms}ms")
    print("  -> 10k/10uF RC debounce filter attenuating transient...")
    time.sleep(dip_ms / 1000.0)
    print("  -> Voltage recovered to 14.2V (Alternator running)")
    print("  -> [RESULT] Debounce succeeded: False shutdown PREVENTED.\n")

def simulate_low_voltage(volts=11.4):
    print(f"\n[EVENT] Simulating Low Battery Voltage ({volts}V)...")
    if volts < 10.8:
        print(f"  -> Critical undervoltage state active! HeadUnit UI alert: RED CRITICAL")
    elif volts < 11.9:
        print(f"  -> Low voltage state active! HeadUnit UI alert: AMBER LOW BATTERY")
    else:
        print(f"  -> Nominal voltage ({volts}V): Normal operating condition.")

def interactive_mode():
    print_banner()
    while True:
        print("\nAvailable Power Simulation Tests:")
        print("  1. Trigger VBUS Power Loss (Safe Shutdown Countdown)")
        print("  2. Simulate Engine Starter Crank Dip (400ms transient)")
        print("  3. Simulate Low Battery Voltage Warning (11.4V)")
        print("  4. Simulate Critical Battery Undervoltage (10.2V)")
        print("  5. Restore Nominal Operating Voltage (14.2V)")
        print("  q. Quit")
        
        try:
            choice = input("\nSelect test [1-5, q]: ").strip().lower()
            if choice == '1':
                try:
                    simulate_vbus_loss(holdoff_seconds=5)
                except KeyboardInterrupt:
                    print("\n\n[ABORTED] VBUS reconnected. Safe shutdown cancelled!\n")
            elif choice == '2':
                simulate_crank_dip(dip_ms=400)
            elif choice == '3':
                simulate_low_voltage(11.4)
            elif choice == '4':
                simulate_low_voltage(10.2)
            elif choice == '5':
                simulate_low_voltage(14.2)
            elif choice in ('q', 'quit', 'exit'):
                print("Exiting simulator.")
                break
            else:
                print("Invalid selection.")
        except (EOFError, KeyboardInterrupt):
            print("\nExiting simulator.")
            break

def main():
    parser = argparse.ArgumentParser(description="HeadUnit OS Power & Safe Shutdown Simulator")
    parser.add_argument("--vbus-loss", action="store_true", help="Simulate VBUS power disconnect")
    parser.add_argument("--crank-dip", action="store_true", help="Simulate 400ms engine crank dip")
    parser.add_argument("--voltage", type=float, help="Set simulated battery voltage")
    parser.add_argument("--holdoff", type=int, default=5, help="Shutdown holdoff in seconds (default 5)")
    args = parser.parse_args()

    if args.vbus_loss:
        print_banner()
        simulate_vbus_loss(holdoff_seconds=args.holdoff)
    elif args.crank_dip:
        print_banner()
        simulate_crank_dip()
    elif args.voltage is not None:
        print_banner()
        simulate_low_voltage(args.voltage)
    else:
        interactive_mode()

if __name__ == '__main__':
    main()
