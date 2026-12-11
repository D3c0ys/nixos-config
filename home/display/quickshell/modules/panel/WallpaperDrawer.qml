// WallpaperDrawer — the wallpaper picker (Mod+Shift+W), sliding UP out of the
// bottom edge of the frame, centred. A row of wallpapers: the selected one is
// large and centred, the others smaller on either side.
//   click a wallpaper → apply it      ←/→ (or scroll) → browse
//   Enter → apply the selected one    Esc → close
// The one on screen now has a white outline; it's selected when you open it.
// Depends on: config/Theme.qml, services/[Wallpaper, PanelState].qml,
//             components/[Drawer, Glyph, StyledText, Icons].qml.
// Used by:    modules/Drawers.qml (bottom edge, centred, part of the input mask).
//
// Wallpapers come from home/display/wallpapers/ (see home/display/wallpaper.nix).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

Drawer {
    id: root

    required property string screenName

    edge: "bottom"
    bodyWidth: Theme.wallpaperPickerWidth
    openHeight: content.implicitHeight + Theme.cardPadding * 2
    open: PanelState.isOpenOn(screenName) && PanelState.page === "wallpaper"
    onClosed: PanelState.drawerClosed()

    // Ask awww what's on screen whenever the picker opens.
    onOpenChanged: if (open) Wallpaper.refresh()

    Loader {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.cardPadding
        }
        active: root.open || root.visible
        sourceComponent: ColumnLayout {
            spacing: Theme.spacing / 2

            ListView {
                id: row
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.wallpaperLargeHeight
                orientation: ListView.Horizontal
                spacing: Theme.spacing
                clip: true
                focus: true
                model: Wallpaper.list

                // Keep the selected (large) one in the middle: the "highlight
                // range" is the centre slot, and StrictlyEnforceRange makes the
                // list scroll so the current item always sits in it.
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: (width - Theme.wallpaperLargeWidth) / 2
                preferredHighlightEnd: (width + Theme.wallpaperLargeWidth) / 2
                highlightMoveDuration: Theme.animDuration

                // Start on the wallpaper that's on screen (once awww has told us).
                function selectCurrent(): void {
                    const i = Wallpaper.list.indexOf(Wallpaper.current);
                    if (i >= 0)
                        currentIndex = i;
                }
                Component.onCompleted: {
                    selectCurrent();
                    forceActiveFocus();
                }
                Connections {
                    target: Wallpaper
                    function onCurrentChanged() {
                        row.selectCurrent();
                    }
                }

                Keys.onLeftPressed: decrementCurrentIndex()
                Keys.onRightPressed: incrementCurrentIndex()
                Keys.onReturnPressed: Wallpaper.set(Wallpaper.list[currentIndex])
                Keys.onEnterPressed: Wallpaper.set(Wallpaper.list[currentIndex])
                Keys.onEscapePressed: PanelState.close()

                delegate: Item {
                    id: card
                    required property string modelData   // the image path
                    required property int index
                    readonly property bool selected: ListView.isCurrentItem
                    readonly property bool onScreen: modelData === Wallpaper.current

                    // Selected = large; the rest small, vertically centred.
                    // The Behaviors animate the size change as you browse.
                    width: selected ? Theme.wallpaperLargeWidth : Theme.wallpaperSmallWidth
                    height: ListView.view.height
                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.animDuration
                            easing.type: Theme.animEasing
                        }
                    }

                    ClippingRectangle {
                        id: frame
                        anchors.centerIn: parent
                        width: parent.width
                        height: card.selected ? Theme.wallpaperLargeHeight : Theme.wallpaperSmallHeight
                        radius: Theme.cornerRadius / 2
                        color: Theme.surface
                        Behavior on height {
                            NumberAnimation {
                                duration: Theme.animDuration
                                easing.type: Theme.animEasing
                            }
                        }

                        Image {
                            anchors.fill: parent
                            source: "file://" + card.modelData
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true      // decode off the UI thread
                            // Decode at thumbnail size, not full resolution.
                            sourceSize: Qt.size(Theme.wallpaperLargeWidth * 2, Theme.wallpaperLargeHeight * 2)
                            opacity: card.selected || hover.containsMouse ? 1 : 0.6
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Theme.animDuration
                                }
                            }
                        }
                    }

                    // White outline on the wallpaper that's on screen now.
                    Rectangle {
                        anchors.fill: frame
                        radius: frame.radius
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.accent
                        visible: card.onScreen
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: frame
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            row.currentIndex = card.index;
                            Wallpaper.set(card.modelData);
                        }
                    }
                }
            }

            // Name of the selected wallpaper, or a hint when there are none.
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Wallpaper.list.length === 0
                    ? "No wallpapers: add images to home/display/wallpapers/ and rebuild"
                    : Wallpaper.fileName(Wallpaper.list[row.currentIndex] ?? "")
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
                elide: Text.ElideMiddle
            }
        }
    }
}
