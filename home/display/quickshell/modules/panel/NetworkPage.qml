// NetworkPage — the Wi-Fi panel (opened by the bar's Wi-Fi icon):
// Wi-Fi on/off, wired status, and nearby networks you can connect to.
//   - click a saved or open network → connect
//   - click a new password-protected network → a password field appears under
//     it; Enter connects (NetworkManager saves it for next time)
//   - the connected network has a Disconnect button; saved ones can be forgotten
// Depends on: config/Theme.qml, services/Network.qml,
//             components/[Card, Glyph, IconButton, StyledText, TextField, Icons].qml,
//             modules/panel/DeviceStatus.qml.
// Used by:    modules/panel/Panel.qml ("network" page).
//
// Scanning only runs while this page exists (the panel's Loader creates it on
// open and destroys it on close), see Component.onCompleted / onDestruction.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

ColumnLayout {
    id: root

    // SSID whose password field is open, "" for none.
    property string passwordFor: ""

    // The list shown. Normally a live binding to Network.networks, which is
    // re-sorted (a NEW array) whenever signal strengths change, and a new
    // array makes the Repeater rebuild every row. While a password field is
    // open that would wipe what you typed, so the order is frozen (a copy)
    // until the field closes. The rows themselves stay live either way.
    property var shown: Network.networks

    function openPassword(ssid: string): void {
        shown = Network.networks.slice();   // assigning breaks the binding = frozen
        passwordFor = ssid;
        PanelState.pin();   // typing: don't let a hover-opened panel close under you
    }
    function closePassword(): void {
        passwordFor = "";
        shown = Qt.binding(() => Network.networks);   // live again
    }

    // A connection that failed for lack of a password reopens the field.
    Connections {
        target: Network
        function onErrorChanged() {
            const n = Network.findNetwork(Network.errorFor);
            if (Network.needsPassword && n && Network.usesPassword(n))
                root.openPassword(Network.errorFor);
        }
    }

    spacing: Theme.spacing

    Component.onCompleted: Network.setScanning(true)
    Component.onDestruction: Network.setScanning(false)

    StyledText {
        text: "Network"
        font.bold: true
        font.pixelSize: Theme.headerDateSize
    }

    DeviceStatus {
        Layout.fillWidth: true
        sections: ["wifi"]
    }

    // Wired connection, only when a cable is connected.
    Card {
        Layout.fillWidth: true
        visible: Network.wired
        implicitHeight: Theme.rowHeight + Theme.cardPadding * 2

        RowLayout {
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: Theme.spacing

            Glyph {
                Layout.preferredWidth: Theme.rowHeight
                text: Icons.ethernet
                color: Theme.accent
            }
            StyledText {
                Layout.fillWidth: true
                text: "Ethernet connected"
            }
        }
    }

    // ── Nearby networks ──
    Card {
        Layout.fillWidth: true
        visible: Network.wifiEnabled
        implicitHeight: list.implicitHeight + Theme.cardPadding * 2

        ColumnLayout {
            id: list
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                Layout.bottomMargin: Theme.spacing / 2
                text: Network.networks.length > 0 ? "Available networks" : "Searching for networks…"
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
            }

            Repeater {
                model: root.shown

                ColumnLayout {
                    id: entry
                    required property var modelData        // a WifiNetwork
                    readonly property string ssid: modelData.name
                    readonly property bool connecting: Network.connectingTo === ssid || modelData.stateChanging
                    readonly property bool hasError: Network.errorFor === ssid && Network.error !== ""

                    Layout.fillWidth: true
                    spacing: 2

                    // One network row.
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Theme.rowHeight
                        radius: Theme.cornerRadius / 2
                        color: rowMouse.containsMouse && !entry.modelData.connected ? Theme.bg : "transparent"

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !entry.modelData.connected && Network.canConnect(entry.modelData)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const n = entry.modelData;
                                if (!n.known && Network.usesPassword(n)) {
                                    if (root.passwordFor === entry.ssid)
                                        root.closePassword();
                                    else
                                        root.openPassword(entry.ssid);
                                } else {
                                    root.closePassword();
                                    Network.connectTo(entry.ssid, "");
                                }
                            }
                        }

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: Theme.cardPadding / 4
                                rightMargin: Theme.cardPadding / 4
                            }
                            spacing: Theme.spacing / 2

                            Glyph {
                                Layout.preferredWidth: Theme.rowHeight - 8
                                text: Icons.wifiStrength(entry.modelData.signalStrength)
                                color: entry.modelData.connected ? Theme.accent : Theme.fg
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                StyledText {
                                    Layout.fillWidth: true
                                    text: entry.ssid
                                    font.bold: entry.modelData.connected
                                    color: entry.modelData.connected ? Theme.accent : Theme.fg
                                    elide: Text.ElideRight
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: entry.connecting ? "Connecting…"
                                        : entry.hasError ? Network.error
                                        : entry.modelData.connected ? "Connected"
                                        : entry.modelData.known ? "Saved"
                                        : !Network.canConnect(entry.modelData) ? "Not supported (enterprise/WEP)"
                                        : ""
                                    color: entry.hasError ? Theme.danger : Theme.fgDim
                                    font.pixelSize: Theme.smallFontSize
                                    elide: Text.ElideRight
                                }
                            }
                            // Lock: needs a password.
                            Glyph {
                                visible: !Network.isOpen(entry.modelData)
                                text: Icons.lock
                                color: Theme.fgDim
                                font.pixelSize: Theme.smallFontSize
                            }
                            // Saved networks can be forgotten (e.g. wrong saved password).
                            IconButton {
                                visible: entry.modelData.known && !entry.modelData.connected
                                icon: Icons.forget
                                iconSize: Theme.smallFontSize + 2
                                color: Theme.fgDim
                                hoverColor: Theme.danger
                                onClicked: Network.forget(entry.ssid)
                            }
                            StyledText {
                                visible: entry.modelData.connected
                                text: "Disconnect"
                                color: disconnectMouse.containsMouse ? Theme.danger : Theme.fgDim
                                font.pixelSize: Theme.smallFontSize
                                MouseArea {
                                    id: disconnectMouse
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Network.disconnectFrom(entry.ssid)
                                }
                            }
                        }
                    }

                    // Password field, under the network being joined.
                    TextField {
                        id: passwordField
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.rowHeight
                        visible: root.passwordFor === entry.ssid
                        password: true
                        placeholder: "Password · Enter to connect"
                        onVisibleChanged: if (visible) focusInput()
                        onAccepted: text => {
                            if (text === "")
                                return;
                            Network.connectTo(entry.ssid, text);
                            root.closePassword();
                        }
                        onCancelled: root.closePassword()
                    }
                }
            }
        }
    }
}
