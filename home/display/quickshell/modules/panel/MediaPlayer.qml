// MediaPlayer — what's playing: album art, title, artist, prev/play-pause/next,
// and a progress bar. Hidden entirely when no media player is running.
// Depends on: config/Theme.qml, services/Media.qml,
//             components/[Card, Glyph, IconButton, StyledText, Icons].qml.
// Used by:    modules/panel/Dashboard.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

Card {
    id: root

    visible: Media.available
    implicitHeight: layout.implicitHeight + Theme.cardPadding * 2

    ColumnLayout {
        id: layout
        anchors {
            fill: parent
            margins: Theme.cardPadding
        }
        spacing: Theme.spacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing

            // Album art. ClippingRectangle clips its children to its rounded
            // corners (a plain Rectangle with `clip` would clip to a square).
            ClippingRectangle {
                Layout.preferredWidth: Theme.mediaArtSize
                Layout.preferredHeight: Theme.mediaArtSize
                radius: Theme.cornerRadius / 2
                color: Theme.bg

                Image {
                    id: art
                    anchors.fill: parent
                    source: Media.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true          // decode off the UI thread
                    sourceSize: Qt.size(Theme.mediaArtSize * 2, Theme.mediaArtSize * 2)
                }
                // Placeholder note icon when there's no art (or it failed to load).
                Glyph {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: Icons.music
                    color: Theme.fgDim
                    font.pixelSize: Theme.iconSize * 2
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: Media.title
                    font.bold: true
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Media.artist
                    color: Theme.fgDim
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Media.album
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                spacing: Theme.spacing / 2

                IconButton {
                    icon: Icons.previous
                    opacity: Media.canPrevious ? 1 : 0.3
                    onClicked: Media.previous()
                }
                IconButton {
                    icon: Media.isPlaying ? Icons.pause : Icons.play
                    iconSize: Theme.iconSize + 6
                    onClicked: Media.playPause()
                }
                IconButton {
                    icon: Icons.next
                    opacity: Media.canNext ? 1 : 0.3
                    onClicked: Media.next()
                }
            }
        }

        // ── Progress: bar + "1:23 / 3:45" (only if the player reports a length) ──
        RowLayout {
            Layout.fillWidth: true
            visible: Media.length > 0
            spacing: Theme.spacing

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.progressHeight
                radius: height / 2
                color: Theme.bg

                Rectangle {
                    width: parent.width * Math.min(1, Media.position / Math.max(1, Media.length))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent
                }
            }
            StyledText {
                text: Media.formatTime(Media.position) + " / " + Media.formatTime(Media.length)
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
            }
        }
    }
}
