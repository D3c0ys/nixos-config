// Icons — every Nerd Font glyph the shell uses, by name, plus helpers that pick
// the right glyph for a state (battery level, volume, ...).
// Depends on: nothing (glyphs come from Theme.iconFont when drawn).
// Used by:    modules/bar/*, modules/panel/* (`import qs.components`, then `Icons.lock`).
//
// Codepoints are from Nerd Fonts' glyphnames.json (names in comments). Material
// Design ("md-") icons live above U+FFFF, which a "\uXXXX" escape can't reach,
// so they're built with String.fromCodePoint().
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function g(code: int): string {
        return String.fromCodePoint(code);
    }

    readonly property string nixos: g(0xf313)              // linux-nixos
    readonly property string wifi: g(0xf05a9)              // md-wifi
    readonly property string wifiOff: g(0xf05aa)           // md-wifi_off
    readonly property string ethernet: g(0xf0200)          // md-ethernet
    readonly property string bluetooth: g(0xf00af)         // md-bluetooth
    readonly property string bluetoothOff: g(0xf00b2)      // md-bluetooth_off
    readonly property string bluetoothConnected: g(0xf00b1) // md-bluetooth_connect
    readonly property string volumeHigh: g(0xf057e)        // md-volume_high
    readonly property string volumeMedium: g(0xf0580)      // md-volume_medium
    readonly property string volumeLow: g(0xf057f)         // md-volume_low
    readonly property string volumeMute: g(0xf075f)        // md-volume_mute
    readonly property string batteryCharging: g(0xf0084)   // md-battery_charging
    readonly property string batteryAlert: g(0xf0083)      // md-battery_alert
    readonly property string brightness: g(0xf00df)       // md-brightness_6
    readonly property string power: g(0xf0425)             // md-power
    readonly property string lock: g(0xf033e)              // md-lock
    readonly property string account: g(0xf0004)           // md-account
    readonly property string suspend: g(0xf0904)           // md-power_sleep
    readonly property string logout: g(0xf0343)            // md-logout
    readonly property string reboot: g(0xf0709)            // md-restart
    readonly property string close: g(0xf0156)             // md-close
    readonly property string play: g(0xf040a)              // md-play
    readonly property string pause: g(0xf03e4)             // md-pause
    readonly property string previous: g(0xf04ae)          // md-skip_previous
    readonly property string next: g(0xf04ad)              // md-skip_next
    readonly property string music: g(0xf0387)             // md-music_note
    readonly property string chevronLeft: g(0xf0141)       // md-chevron_left
    readonly property string chevronRight: g(0xf0142)      // md-chevron_right
    readonly property string bell: g(0xf009a)              // md-bell
    readonly property string bellOff: g(0xf009b)           // md-bell_off
    readonly property string clearAll: g(0xf039f)          // md-notification_clear_all
    readonly property string mic: g(0xf036c)               // md-microphone
    readonly property string micOff: g(0xf036d)            // md-microphone_off
    readonly property string speaker: g(0xf04c3)           // md-speaker
    readonly property string radioOn: g(0xf043e)           // md-radiobox_marked
    readonly property string radioOff: g(0xf043d)          // md-radiobox_blank
    readonly property string forget: g(0xf01b4)            // md-delete
    readonly property string eye: g(0xf0208)               // md-eye
    readonly property string eyeOff: g(0xf0209)            // md-eye_off
    readonly property string cpu: g(0xf0ee0)               // md-cpu_64_bit
    readonly property string memory: g(0xf035b)            // md-memory
    readonly property string traffic: g(0xf04e2)           // md-swap_vertical
    readonly property string health: g(0xf05f6)            // md-heart_pulse
    readonly property string down: g(0xf19b3)              // md-arrow_down_thin
    readonly property string up: g(0xf19b2)               // md-arrow_up_thin
    readonly property string performance: g(0xf04c5)       // md-speedometer
    readonly property string powerSaver: g(0xf032a)        // md-leaf
    readonly property string adaptive: g(0xf006a)          // md-autorenew
    readonly property string plug: g(0xf06a5)              // md-power_plug
    readonly property string batteryHealth: g(0xf1211)     // md-battery_heart_variant
    readonly property string search: g(0xf0349)            // md-magnify

    // A glyph for a Bluetooth device, from the icon name BlueZ reports
    // (freedesktop names like "audio-headset", "input-mouse").
    function bluetoothDevice(iconName: string): string {
        const n = iconName ?? "";
        if (n.includes("headset"))
            return g(0xf02ce);                               // md-headset
        if (n.includes("headphone") || n.includes("audio-card"))
            return g(0xf02cb);                               // md-headphones
        if (n.includes("audio") || n.includes("speaker"))
            return g(0xf09a2);                               // md-speaker_bluetooth
        if (n.includes("mouse"))
            return g(0xf037d);                               // md-mouse
        if (n.includes("keyboard"))
            return g(0xf030c);                               // md-keyboard
        if (n.includes("phone"))
            return g(0xf011c);                               // md-cellphone
        if (n.includes("gaming") || n.includes("joystick"))
            return g(0xf0297);                               // md-gamepad_variant
        if (n.includes("computer"))
            return g(0xf0322);                               // md-laptop
        return bluetooth;
    }

    // md-wifi_strength_outline (no bars), then _1 … _4 (0xf091f, f0922, f0925, f0928:
    // three codepoints apart, each followed by its _alert/_lock variants).
    function wifiStrength(level: real): string {
        if (level < 0.1)
            return g(0xf092f);
        const bars = Math.min(4, Math.max(1, Math.ceil(level * 4)));
        return g(0xf091f + (bars - 1) * 3);
    }

    // md-battery_outline (empty), md-battery_10 … md-battery_90 (consecutive
    // codepoints 0xf007a–0xf0082), md-battery (full).
    function battery(percent: int, charging: bool): string {
        if (charging)
            return batteryCharging;
        if (percent <= 5)
            return batteryAlert;
        if (percent >= 95)
            return g(0xf0079);
        const tens = Math.max(1, Math.round(percent / 10));   // 1..9
        return g(0xf007a + tens - 1);
    }

    function volume(level: real, muted: bool): string {
        if (muted || level <= 0)
            return volumeMute;
        return level < 0.34 ? volumeLow : level < 0.67 ? volumeMedium : volumeHigh;
    }
}
