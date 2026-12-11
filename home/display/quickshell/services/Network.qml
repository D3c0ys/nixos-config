// Network — Wi-Fi on/off, the connected network, wired state, and the list of
// nearby Wi-Fi networks with connect / disconnect / forget.
// Depends on: NetworkManager (networking.networkmanager.enable).
// Used by:    modules/bar/StatusIcons.qml, modules/panel/DeviceStatus.qml,
//             modules/panel/NetworkPage.qml.
//
// Spec deviation: the spec suggests polling `nmcli`. This Quickshell version
// has a native Quickshell.Networking module that talks to NetworkManager over
// D-Bus and gets change events, so nothing polls, even for the bar icon.
//
// Scanning for networks costs battery, so it's only on while the network
// page is open (NetworkPage turns it on and off).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property bool available: Networking.backend === NetworkBackendType.NetworkManager
    readonly property bool wifiEnabled: Networking.wifiEnabled

    // `devices` is an object model; `.values` is a plain JS array of its items.
    // These bindings re-run when the list or the `connected` flags change.
    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifiDevice?.networks.values.find(n => n.connected) ?? null
    readonly property string ssid: wifiNetwork?.name ?? ""
    readonly property bool wifiConnected: ssid !== ""
    readonly property real signal: wifiNetwork?.signalStrength ?? 0     // 0–1
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)

    // Nearby networks: connected first, then saved ones, then by signal.
    // Hidden networks (no name) are left out.
    readonly property var networks: {
        if (!wifiDevice)
            return [];
        return wifiDevice.networks.values
            .filter(n => n.name !== "")
            .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength));
    }

    // Feedback for the network page.
    property string connectingTo: ""   // SSID we're trying to join
    property string errorFor: ""       // SSID of the last failed attempt
    property string error: ""          // human-readable reason
    property bool needsPassword: false // the last failure was "a password is needed"

    function setWifiEnabled(on: bool): void {
        Networking.wifiEnabled = on;
    }

    function setScanning(on: bool): void {
        if (wifiDevice)
            wifiDevice.scannerEnabled = on;
    }

    function findNetwork(name: string): var {
        return wifiDevice?.networks.values.find(n => n.name === name) ?? null;
    }

    // WPA/WPA2/WPA3 personal: a password we can ask for. Enterprise (EAP) and
    // WEP need more than a password, so we don't offer to connect to those.
    function usesPassword(network: var): bool {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(network.security);
    }
    function isOpen(network: var): bool {
        return [WifiSecurityType.Open, WifiSecurityType.Owe].includes(network.security);
    }
    function canConnect(network: var): bool {
        return network.known || isOpen(network) || usesPassword(network);
    }

    // Connect to a network by SSID. With a password → connectWithPsk (NM saves
    // it for next time); without → plain connect, which works for saved and
    // open networks and fails with NoSecrets if a password is needed.
    function connectTo(name: string, password: string): void {
        const network = findNetwork(name);
        if (!network)
            return;
        connectingTo = name;
        errorFor = "";
        error = "";
        needsPassword = false;

        // `network.connectionFailed` is a signal; connect a one-off handler to
        // it, and disconnect it again after the first failure.
        const onFailed = reason => {
            network.connectionFailed.disconnect(onFailed);
            if (root.connectingTo === name)
                root.connectingTo = "";
            root.errorFor = name;
            root.needsPassword = reason === ConnectionFailReason.NoSecrets;
            root.error = reason === ConnectionFailReason.NoSecrets
                ? (password ? "Wrong password?" : "Password required")
                : reason === ConnectionFailReason.WifiAuthTimeout ? "Timed out. Wrong password?"
                : reason === ConnectionFailReason.WifiNetworkLost ? "Network out of range"
                : "Couldn't connect";
        };
        network.connectionFailed.connect(onFailed);

        if (password)
            network.connectWithPsk(password);
        else
            network.connect();
    }

    function disconnectFrom(name: string): void {
        findNetwork(name)?.disconnect();
    }

    // Delete the saved settings (e.g. a wrong saved password).
    function forget(name: string): void {
        findNetwork(name)?.forget();
    }

    // Once the network we were joining is connected, clear the "connecting" state.
    onSsidChanged: {
        if (ssid !== "" && ssid === connectingTo) {
            connectingTo = "";
            errorFor = "";
            error = "";
        }
    }
}
