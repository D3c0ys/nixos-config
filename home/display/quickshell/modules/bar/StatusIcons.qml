// StatusIcons — wifi, bluetooth, volume, battery, showing live state.
// Each opens its own panel beside it: Wi-Fi → network, Bluetooth → bluetooth,
// volume → sound, battery → battery.
// Depends on: config/Theme.qml, services/[Network, Bluetooth, Audio, Battery].qml,
//             components/Icons.qml, modules/bar/BarButton.qml.
// Used by:    modules/bar/Bar.qml.
//
// All state comes from event-driven services, so these icons update the
// moment something changes, and nothing polls while the panel is closed.
// Different `key`s mean clicking another icon moves the open panel to it,
// while clicking the same icon again closes it.
import QtQuick
import qs.config
import qs.services
import qs.components

Column {
    id: root

    required property string screenName

    BarButton {
        screenName: root.screenName
        page: "network"
        key: "wifi"
        icon: Network.wired ? Icons.ethernet
            : Network.wifiEnabled ? Icons.wifi
            : Icons.wifiOff
        idleColor: Network.wired || Network.wifiConnected ? Theme.fg : Theme.fgDim
    }

    BarButton {
        visible: Bluetooth.available
        screenName: root.screenName
        page: "bluetooth"
        key: "bluetooth"
        icon: Bluetooth.connected ? Icons.bluetoothConnected
            : Bluetooth.enabled ? Icons.bluetooth
            : Icons.bluetoothOff
        idleColor: Bluetooth.enabled ? Theme.fg : Theme.fgDim
    }

    BarButton {
        screenName: root.screenName
        page: "audio"
        key: "volume"
        icon: Icons.volume(Audio.volume, Audio.muted)
        idleColor: Audio.muted ? Theme.fgDim : Theme.fg
    }

    BarButton {
        visible: Battery.available
        screenName: root.screenName
        page: "battery"
        key: "battery"
        icon: Icons.battery(Battery.percent, Battery.charging)
        idleColor: Battery.charging ? Theme.fg
                 : Battery.percent <= 15 ? Theme.danger
                 : Battery.percent <= 30 ? Theme.warn
                 : Theme.fg
    }
}
