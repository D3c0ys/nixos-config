// Exclusion — an invisible strip that reserves space along ONE screen edge.
// Depends on: config/Theme.qml.
// Used by:    shell.qml (four per screen: top, bottom, left, right).
//
// Its only job is to tell niri "keep N px on this edge free", so windows tile
// inside the frame instead of under it. It draws nothing and takes no input.
// The frame itself lives in Drawers.qml, which deliberately ignores exclusive
// zones so it can cover the whole screen (see the comment there).
//
// One layer-shell surface can only reserve space on one edge, hence one per edge.
// A surface anchored to three edges reserves space on the middle one, e.g.
// anchored top+left+right → reserves at the top.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

PanelWindow {
    id: root

    // "top" | "bottom" | "left" | "right"
    required property string edge

    // The right edge is the thick bar; the others are the thin frame.
    readonly property int thickness: edge === "right" ? Theme.barWidth : Theme.frameWidth

    // Anchor to every edge except the opposite one.
    anchors {
        top: root.edge !== "bottom"
        bottom: root.edge !== "top"
        left: root.edge !== "right"
        right: root.edge !== "left"
    }
    // Only the dimension across the edge matters; the other is stretched by the anchors.
    implicitWidth: thickness
    implicitHeight: thickness

    exclusionMode: ExclusionMode.Normal
    exclusiveZone: thickness

    color: "transparent"

    // An empty Region = an empty input mask: every click goes straight through.
    mask: Region {}

    WlrLayershell.namespace: "qs-exclusion"
}
