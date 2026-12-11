// Bluetooth — adapter on/off, devices (paired and nearby), connect / disconnect
// / pair / forget, via BlueZ.
// Depends on: BlueZ (hardware.bluetooth.enable in the host config).
// Used by:    modules/bar/StatusIcons.qml, modules/panel/DeviceStatus.qml,
//             modules/panel/BluetoothPage.qml.
//
// BlueZ pushes changes over D-Bus, so nothing polls. Searching for nearby
// devices ("discovery") costs battery and radio time, so it only runs while
// the Bluetooth page is open (BluetoothPage turns it on and off).
// The singleton is named Bluetooth too; inside this file `QsBt.Bluetooth` is
// Quickshell's, thanks to the `as QsBt` import alias.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth as QsBt

Singleton {
    id: root

    readonly property var adapter: QsBt.Bluetooth.defaultAdapter

    // False if there's no adapter, or BlueZ isn't running.
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false

    // Every device BlueZ knows: paired ones, plus nearby ones while discovering.
    readonly property var devices: adapter ? Array.from(adapter.devices.values) : []

    // Paired: connected first, then by name.
    readonly property var paired: devices
        .filter(d => d.paired)
        .sort((a, b) => (b.connected - a.connected) || label(a).localeCompare(label(b)))
    // Found nearby but not paired; nameless ones (just an address) last.
    readonly property var nearby: devices
        .filter(d => !d.paired)
        .sort((a, b) => ((b.name !== "") - (a.name !== "")) || label(a).localeCompare(label(b)))

    readonly property var connectedDevices: devices.filter(d => d.connected)
    readonly property bool connected: connectedDevices.length > 0
    // "WH-1000XM4", "WH-1000XM4 +1" for several, "" for none.
    readonly property string deviceName: {
        if (!connected)
            return "";
        const first = label(connectedDevices[0]);
        return connectedDevices.length > 1 ? `${first} +${connectedDevices.length - 1}` : first;
    }

    function label(device: var): string {
        return device.name || device.deviceName || device.address;
    }

    function setEnabled(on: bool): void {
        if (available)
            adapter.enabled = on;
    }

    function setDiscovering(on: bool): void {
        if (available && enabled && adapter.discovering !== on)
            adapter.discovering = on;
    }

    // Click on a paired device: connect, or disconnect if it's connected.
    function toggleConnection(device: var): void {
        if (device.connected)
            device.disconnect();
        else
            device.connect();
    }

    // Click on a nearby device: pair, then trust it (so it may reconnect on
    // its own later) and connect once pairing finishes. Devices that need a
    // PIN or code confirmation can't be paired from here (no pairing agent);
    // use `bluetoothctl` for those.
    function pair(device: var): void {
        const onPaired = () => {
            if (!device.paired)
                return;
            device.pairedChanged.disconnect(onPaired);
            device.trusted = true;
            device.connect();
        };
        device.pairedChanged.connect(onPaired);
        device.pair();
    }

    function forget(device: var): void {
        device.forget();
    }
}
