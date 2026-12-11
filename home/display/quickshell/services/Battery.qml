// Battery — charge level, charging state and time left, from UPower.
// Depends on: the UPower daemon (services.upower.enable in the host config).
// Used by:    modules/bar/StatusIcons.qml, modules/panel/DeviceStatus.qml,
//             modules/panel/BatteryPage.qml.
//
// UPower pushes changes over D-Bus, so nothing here polls. `displayDevice` is
// UPower's combined view of all batteries (what a desktop battery icon shows).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice

    // False on machines without a battery, or before UPower answers.
    readonly property bool available: device !== null && device.ready && device.isPresent

    // UPower's percentage is 0–1 (energy / capacity); we expose 0–100.
    readonly property int percent: Math.round((device?.percentage ?? 0) * 100)

    readonly property bool charging: device?.state === UPowerDeviceState.Charging
                                  || device?.state === UPowerDeviceState.PendingCharge
    readonly property bool full: device?.state === UPowerDeviceState.FullyCharged
    readonly property bool onBattery: UPower.onBattery

    // Wear: capacity now vs. when new, 0–100, from the real laptop battery
    // (the combined displayDevice doesn't carry it).
    readonly property var laptopBattery: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    readonly property bool healthSupported: laptopBattery?.healthSupported ?? false
    readonly property real health: laptopBattery?.healthPercentage ?? 0

    // Seconds until full (charging) or empty (discharging); 0 = unknown.
    readonly property real secondsLeft: charging ? (device?.timeToFull ?? 0) : (device?.timeToEmpty ?? 0)

    // "2h 05m", or "" when UPower doesn't know yet.
    readonly property string timeLeftText: {
        if (secondsLeft <= 0)
            return "";
        const minutes = Math.round(secondsLeft / 60);
        const h = Math.floor(minutes / 60);
        const m = minutes % 60;
        return h > 0 ? `${h}h ${String(m).padStart(2, "0")}m` : `${m}m`;
    }

    // One line for the panel, e.g. "Charging · 1h 20m to full" / "2h 05m left".
    readonly property string statusText: {
        if (full)
            return "Fully charged";
        if (charging)
            return timeLeftText ? `Charging · ${timeLeftText} to full` : "Charging";
        return timeLeftText ? `${timeLeftText} left` : "On battery";
    }
}
