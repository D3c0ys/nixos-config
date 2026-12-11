// PowerMode — the battery panel's power mode, applied to the system's power
// profile (power-profiles-daemon):
//   "performance" → always Performance
//   "powersaver"  → always Power saver
//   "adaptive"    → Performance while plugged in, Power saver on battery;
//                   switches by itself when you plug in or unplug.
// The chosen mode is saved, so it survives restarts and reboots.
// Depends on: power-profiles-daemon (services.power-profiles-daemon in the
//             host config), UPower (plugged in or not).
// Used by:    shell.qml (started at launch, so Adaptive works with the panel
//             closed), modules/panel/BatteryPage.qml.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property string mode: settings.mode

    // The profile the current mode asks for. A binding: it re-evaluates when
    // the mode changes AND when UPower.onBattery flips (plug / unplug).
    // Some machines have no Performance profile; then Balanced stands in.
    readonly property int performanceProfile: PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.Balanced
    readonly property int wanted: mode === "performance" ? performanceProfile
                                : mode === "powersaver" ? PowerProfile.PowerSaver
                                : UPower.onBattery ? PowerProfile.PowerSaver : performanceProfile

    // What's actually active right now (could also be changed by another tool).
    readonly property int active: PowerProfiles.profile

    function setMode(newMode: string): void {
        settings.mode = newMode;   // saved automatically (see onAdapterUpdated)
    }

    function apply(): void {
        if (PowerProfiles.profile !== wanted)
            PowerProfiles.profile = wanted;
    }

    // Whenever the wanted profile changes (mode picked, charger plugged or
    // unplugged), set it.
    onWantedChanged: apply()

    function profileName(profile: int): string {
        return profile === PowerProfile.Performance ? "Performance"
             : profile === PowerProfile.PowerSaver ? "Power saving"
             : "Balanced";
    }

    // Saved settings: a small JSON file in Quickshell's state folder
    // (~/.local/state/quickshell/…/power.json). JsonAdapter maps its
    // properties to the file's keys; `writeAdapter()` saves them.
    FileView {
        path: Quickshell.statePath("power.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoaded: root.apply()
        // First run: no file yet → write the default, then apply it.
        // Qt.callLater runs the write after this failed read has fully
        // finished; writing from inside its handler gets dropped (and warns).
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                Qt.callLater(writeAdapter);
            root.apply();
        }

        JsonAdapter {
            id: settings
            property string mode: "adaptive"
        }
    }
}
