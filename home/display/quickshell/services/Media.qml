// Media — the active MPRIS media player (Spotify, Firefox, mpv, ...).
// Depends on: services/PanelState.qml (to only tick the position while visible).
// Used by:    modules/panel/MediaPlayer.qml.
//
// Players announce themselves over D-Bus; track/state changes are pushed.
// The one exception is the playback position, which MPRIS doesn't push: the
// docs say to re-read it with a timer. That timer runs once per second and
// only while the panel is open AND something is playing.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.services

Singleton {
    id: root

    // The player that's playing, else the first one; null when there are none.
    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool available: player !== null

    readonly property string title: player?.trackTitle || player?.identity || ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string album: player?.trackAlbum ?? ""
    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property bool isPlaying: player?.isPlaying ?? false

    // Seconds. `length` is 0 when the player doesn't report it.
    readonly property real position: player?.position ?? 0
    readonly property real length: player?.lengthSupported ? player.length : 0

    readonly property bool canPrevious: player?.canGoPrevious ?? false
    readonly property bool canNext: player?.canGoNext ?? false
    readonly property bool canPlayPause: player?.canTogglePlaying ?? false

    function playPause(): void {
        if (canPlayPause)
            player.togglePlaying();
    }
    function next(): void {
        if (canNext)
            player.next();
    }
    function previous(): void {
        if (canPrevious)
            player.previous();
    }

    // "3:07" from seconds.
    function formatTime(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }

    Timer {
        interval: 1000
        repeat: true
        running: PanelState.open && root.isPlaying && (root.player?.positionSupported ?? false)
        // Emitting the change signal makes every binding re-read `position`.
        onTriggered: root.player.positionChanged()
    }
}
