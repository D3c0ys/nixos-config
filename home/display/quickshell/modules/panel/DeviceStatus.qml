// DeviceStatus — battery, volume, brightness, Wi-Fi and Bluetooth in one card.
// `sections` picks which rows to show (the smaller pages show just one or two).
// Depends on: config/Theme.qml, services/[Battery, Audio, Brightness, Network, Bluetooth].qml,
//             components/[Card, Glyph, IconButton, Slider, Toggle, StyledText, Icons].qml.
// Used by:    modules/panel/[Dashboard, NetworkPage, AudioPage].qml.
//
// Every value here is a binding to a service, so the card updates by itself
// (e.g. pressing the volume keys moves the slider). Controls never change
// their own state: they call the service, and the new value flows back.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Card {
    id: root

    // Which rows to show; pages pick a subset, e.g. ["wifi"]. Default: all.
    property var sections: ["battery", "volume", "brightness", "wifi", "bluetooth"]

    implicitHeight: rows.implicitHeight + Theme.cardPadding * 2

    // Inline component: a reusable type that only exists inside this file.
    // Icon on the left, title + subtitle, and a control on the right.
    component LabelledRow: RowLayout {
        property alias icon: glyph.text
        property alias iconColor: glyph.color
        property alias title: titleText.text
        property alias subtitle: subtitleText.text
        default property alias control: controlSlot.data   // children go on the right

        Layout.fillWidth: true
        Layout.preferredHeight: Theme.rowHeight
        spacing: Theme.spacing

        Glyph {
            id: glyph
            Layout.preferredWidth: Theme.rowHeight
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                id: titleText
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            StyledText {
                id: subtitleText
                Layout.fillWidth: true
                visible: text !== ""
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
                elide: Text.ElideRight
            }
        }
        Item {
            id: controlSlot
            implicitWidth: childrenRect.width
            implicitHeight: childrenRect.height
        }
    }

    // Icon + slider + "75%".
    component SliderRow: RowLayout {
        property alias icon: iconButton.icon
        property alias value: slider.value
        signal iconClicked
        signal moved(real value)

        Layout.fillWidth: true
        Layout.preferredHeight: Theme.rowHeight
        spacing: Theme.spacing

        IconButton {
            id: iconButton
            Layout.preferredWidth: Theme.rowHeight
            Layout.fillHeight: true
            onClicked: parent.iconClicked()
        }
        Slider {
            id: slider
            Layout.fillWidth: true
            onMoved: value => parent.moved(value)
        }
        StyledText {
            Layout.preferredWidth: Theme.valueLabelWidth
            horizontalAlignment: Text.AlignRight
            text: Math.round(slider.value * 100) + "%"
        }
    }

    ColumnLayout {
        id: rows
        anchors {
            fill: parent
            margins: Theme.cardPadding
        }
        spacing: Theme.spacing / 2

        // ── Battery ──
        LabelledRow {
            visible: root.sections.includes("battery") && Battery.available
            icon: Icons.battery(Battery.percent, Battery.charging)
            iconColor: Battery.charging ? Theme.accent
                     : Battery.percent <= 15 ? Theme.danger
                     : Battery.percent <= 30 ? Theme.warn
                     : Theme.fg
            title: Battery.percent + "%"
            subtitle: Battery.statusText
        }

        // ── Volume (click the icon to mute) ──
        SliderRow {
            visible: root.sections.includes("volume")
            enabled: Audio.available
            icon: Icons.volume(Audio.volume, Audio.muted)
            value: Audio.volume
            onIconClicked: Audio.toggleMute()
            onMoved: value => Audio.setVolume(value)
        }

        // ── Brightness ──
        SliderRow {
            visible: root.sections.includes("brightness") && Brightness.available
            icon: Icons.brightness
            value: Brightness.level
            onMoved: value => Brightness.set(value)
        }

        // ── Wi-Fi ──
        LabelledRow {
            visible: root.sections.includes("wifi")
            enabled: Network.available
            icon: Network.wifiEnabled ? Icons.wifi : Icons.wifiOff
            iconColor: Network.wifiConnected ? Theme.accent : Theme.fgDim
            title: "Wi-Fi"
            subtitle: !Network.wifiEnabled ? "Off"
                    : Network.wifiConnected ? Network.ssid
                    : "Not connected"

            Toggle {
                checked: Network.wifiEnabled
                onToggled: value => Network.setWifiEnabled(value)
            }
        }

        // ── Bluetooth ──
        LabelledRow {
            visible: root.sections.includes("bluetooth")
            enabled: Bluetooth.available
            icon: Bluetooth.connected ? Icons.bluetoothConnected
                : Bluetooth.enabled ? Icons.bluetooth
                : Icons.bluetoothOff
            iconColor: Bluetooth.connected ? Theme.accent : Theme.fgDim
            title: "Bluetooth"
            subtitle: !Bluetooth.available ? "Unavailable"
                    : !Bluetooth.enabled ? "Off"
                    : Bluetooth.connected ? Bluetooth.deviceName
                    : "On"

            Toggle {
                enabled: Bluetooth.available
                checked: Bluetooth.enabled
                onToggled: value => Bluetooth.setEnabled(value)
            }
        }
    }
}
