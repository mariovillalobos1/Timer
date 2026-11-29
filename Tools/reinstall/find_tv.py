#!/usr/bin/env python3
"""Pick the paired, physical Apple TV from `devicectl list devices --json-output`.

Usage: find_tv.py DEVICES_JSON [TV_NAME]
Prints three lines: the device identifier, its name, and its connection state.
Prints nothing if no suitable Apple TV is found.
"""
import json, sys
devices = json.load(open(sys.argv[1])).get("result", {}).get("devices", [])
wanted = (sys.argv[2] if len(sys.argv) > 2 else "").strip().lower()
for d in devices:
    hw = d.get("hardwareProperties", {})
    props = d.get("deviceProperties", {})
    conn = d.get("connectionProperties", {})
    name = props.get("name", "")
    # Xcode's device list includes simulators too; only a real, paired Apple TV will do.
    real = hw.get("reality") == "physical" or (hw.get("reality") is None and hw.get("ecid"))
    if hw.get("platform") == "tvOS" and real \
            and conn.get("pairingState") == "paired" \
            and (not wanted or name.lower() == wanted):
        state = ", ".join(f"{k}={v}" for k, v in [
            ("tunnel", conn.get("tunnelState")),
            ("developerMode", props.get("developerModeStatus")),
            ("ddiServices", props.get("ddiServicesAvailable")),
        ] if v is not None)
        print(d.get("identifier", ""))
        print(name)
        print(state or "unknown")
        break
