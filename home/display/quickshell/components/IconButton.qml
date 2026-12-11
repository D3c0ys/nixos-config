// IconButton — a Nerd Font glyph you can click. Brightens on hover.
// Depends on: config/Theme.qml.
// Used by:    modules/bar/BarButton.qml, and panel pages (later milestones).
//
// `signal clicked` declares an event; users write `onClicked: ...` to react,
// exactly like with built-in types.
import QtQuick
import qs.config

Item {
    id: root

    property string icon: ""          // the glyph, e.g. Icons.lock
    property color color: Theme.fg    // colour when not hovered
    property color hoverColor: Theme.accent
    property int iconSize: Theme.iconSize
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: glyph.implicitWidth
    implicitHeight: glyph.implicitHeight

    Text {
        id: glyph
        anchors.centerIn: parent
        text: root.icon
        font.family: Theme.iconFont
        font.pixelSize: root.iconSize
        color: root.hovered ? root.hoverColor : root.color

        // A Behavior animates every change of the property it's attached to,
        // wherever the change comes from (hover, active state, theme edit).
        // It runs only while the colour changes, so it costs nothing at rest.
        Behavior on color {
            ColorAnimation {
                duration: Theme.animDuration
                easing.type: Theme.animEasing
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
