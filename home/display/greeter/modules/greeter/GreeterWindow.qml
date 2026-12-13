// GreeterWindow — one full-screen layer-shell window per monitor.
// Depends on: modules/greeter/GreeterContent.qml.
// Used by:    shell.qml.
//
// Only the primary monitor's window takes the keyboard (Exclusive): two
// windows can't both hold it. The others mirror what's typed (Greeter.buffer).
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

PanelWindow {
    id: window

    property bool primary: false

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-greeter"
    WlrLayershell.keyboardFocus: primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: Theme.bg

    GreeterContent {
        anchors.fill: parent
        primary: window.primary
    }
}
