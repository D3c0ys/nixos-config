// Workspaces — one dot per niri workspace on this monitor, top to bottom.
// The active one stretches into a pill; urgent ones turn red; click to switch.
// Depends on: config/Theme.qml, services/Niri.qml.
// Used by:    modules/bar/Bar.qml.
//
// Updates are pushed by niri's event stream (services/Niri.qml), never polled.
import QtQuick
import qs.config
import qs.services

Column {
    id: root

    required property string screenName   // only show this monitor's workspaces

    // A binding: recomputed whenever Niri.workspaces is reassigned.
    readonly property var list: Niri.workspacesOn(screenName)

    spacing: Theme.workspaceDot

    Repeater {
        // A count (not the array itself) keeps the dots alive between updates.
        // With the array as model, every niri event would destroy and recreate
        // all dots, so nothing could animate; with a count, existing dots stay
        // and only their bindings to `root.list[index]` change.
        model: root.list.length

        Rectangle {
            id: dot
            required property int index
            readonly property var ws: root.list[index] ?? {}

            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.workspaceDot
            height: ws.is_active ? Theme.workspaceActive : Theme.workspaceDot
            radius: width / 2
            color: ws.is_urgent ? Theme.danger
                 : ws.is_active ? Theme.accent
                 : mouse.containsMouse ? Theme.fg
                 : Theme.fgDim

            // These only run while a value changes (switching workspace), never at rest.
            Behavior on height {
                NumberAnimation {
                    duration: Theme.animDuration
                    easing.type: Theme.animEasing
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: Theme.animDuration
                    easing.type: Theme.animEasing
                }
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                // Bigger hit area than the 8 px dot, so it's easy to click.
                anchors.margins: -Theme.workspaceDot / 2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.focusWorkspace(dot.ws)
            }
        }
    }
}
