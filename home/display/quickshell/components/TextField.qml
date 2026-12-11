// TextField — a single-line text input with a placeholder, optionally a
// password field with a show/hide eye. Emits `accepted(text)` on Enter.
// Depends on: config/Theme.qml, components/[IconButton, StyledText, Icons].qml.
// Used by:    modules/panel/NetworkPage.qml (Wi-Fi password),
//             modules/panel/LauncherDrawer.qml (search).
//
// Typing needs keyboard focus. The panel window asks niri for keyboard focus
// "on demand", which niri grants when you click in the window, so clicking
// the field and typing just works. `forceActiveFocus()` (called by the page
// when the field appears) puts the cursor in it right away.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    property bool revealed: false      // password shown in clear text

    signal accepted(string text)
    signal cancelled
    signal navigate(int delta)         // ↑ = -1, ↓ = +1, for moving through a result list

    function focusInput(): void {
        input.forceActiveFocus();
    }

    implicitHeight: Theme.rowHeight
    radius: Theme.cornerRadius / 2
    color: Theme.bg
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.surface

    RowLayout {
        anchors {
            fill: parent
            leftMargin: Theme.cardPadding / 2
            rightMargin: Theme.cardPadding / 4
        }
        spacing: Theme.spacing / 2

        TextInput {
            id: input
            Layout.fillWidth: true
            color: Theme.fg
            selectionColor: Theme.accent
            selectedTextColor: Theme.bg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            clip: true
            echoMode: root.password && !root.revealed ? TextInput.Password : TextInput.Normal
            onAccepted: root.accepted(text)
            Keys.onEscapePressed: root.cancelled()
            Keys.onUpPressed: root.navigate(-1)
            Keys.onDownPressed: root.navigate(1)

            // Placeholder, shown while empty.
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: root.placeholder
                color: Theme.fgDim
            }
        }

        IconButton {
            visible: root.password
            Layout.preferredWidth: Theme.rowHeight - 8
            Layout.fillHeight: true
            icon: root.revealed ? Icons.eyeOff : Icons.eye
            color: Theme.fgDim
            onClicked: root.revealed = !root.revealed
        }
    }
}
