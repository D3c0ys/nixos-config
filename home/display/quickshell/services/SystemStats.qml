// SystemStats — CPU usage, memory usage and network speed, with a short
// history of the network speed for the graph.
// Depends on: the kernel's /proc files (no extra programs).
// Used by:    modules/panel/SystemHealth.qml.
//
// The kernel offers no change events for these, so they're sampled, once a
// second and ONLY while something shows them: the card calls `start()` when
// it appears and `stop()` when it goes, and the timer runs while at least one
// card is on screen. With the panel closed, nothing here runs.
//
// How the numbers are worked out:
//   CPU     /proc/stat's first line counts time spent per state since boot;
//           usage = 1 − (idle time gained) / (total time gained) since last sample.
//   Memory  /proc/meminfo: used = MemTotal − MemAvailable ("available" is what
//           apps could still get, counting caches the kernel can drop).
//   Network /proc/net/dev: bytes received/sent per interface since boot; speed
//           = bytes gained / seconds since last sample, summed over real
//           interfaces (not loopback or virtual ones like docker bridges).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int historyLength: 60   // samples kept for the graph (1 per second)

    property real cpu: 0              // 0–1
    property real memUsed: 0          // bytes
    property real memTotal: 0         // bytes
    readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0   // 0–1
    property real rxRate: 0           // bytes per second, download
    property real txRate: 0           // bytes per second, upload
    property var rxHistory: []        // last `historyLength` rxRate values, oldest first
    property var txHistory: []

    // How many cards are showing us; sampling runs while > 0.
    property int users: 0
    function start(): void {
        users++;
    }
    function stop(): void {
        users = Math.max(0, users - 1);
    }

    // Previous raw counters, for the "since last sample" differences.
    property var prevCpu: null       // { idle, total }
    property var prevNet: null       // { rx, tx, time }

    // "1.2 MB/s", "340 KB/s", "12 B/s" (1 KB = 1024 B).
    function formatRate(bytesPerSecond: real): string {
        return formatBytes(bytesPerSecond) + "/s";
    }
    function formatBytes(bytes: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let value = bytes;
        let i = 0;
        while (value >= 1024 && i < units.length - 1) {
            value /= 1024;
            i++;
        }
        return (i === 0 || value >= 100 ? Math.round(value) : value.toFixed(1)) + " " + units[i];
    }

    function push(history: var, value: real): var {
        const next = history.concat([value]);
        return next.length > historyLength ? next.slice(next.length - historyLength) : next;
    }

    function sample(): void {
        statFile.reload();
        memFile.reload();
        netFile.reload();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.users > 0
        triggeredOnStart: true      // a first reading the moment the card opens
        onTriggered: root.sample()
        // Leaving the screen: forget the old counters and graph, so the next
        // opening doesn't compare against minutes-old numbers.
        onRunningChanged: {
            if (!running) {
                root.prevCpu = null;
                root.prevNet = null;
                root.rxHistory = [];
                root.txHistory = [];
            }
        }
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            // "cpu  user nice system idle iowait irq softirq steal ..."
            const fields = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = fields[3] + (fields[4] ?? 0);           // idle + iowait
            const total = fields.slice(0, 8).reduce((a, b) => a + b, 0);
            if (root.prevCpu && total > root.prevCpu.total)
                root.cpu = 1 - (idle - root.prevCpu.idle) / (total - root.prevCpu.total);
            root.prevCpu = { idle, total };
        }
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            const kb = name => {
                const m = text().match(new RegExp("^" + name + ":\\s+(\\d+)", "m"));
                return m ? Number(m[1]) * 1024 : 0;
            };
            root.memTotal = kb("MemTotal");
            root.memUsed = root.memTotal - kb("MemAvailable");
        }
    }

    FileView {
        id: netFile
        path: "/proc/net/dev"
        onLoaded: {
            // Two header lines, then "  iface: rxBytes rxPackets … txBytes …"
            // (field 0 = received bytes, field 8 = sent bytes).
            let rx = 0, tx = 0;
            for (const line of text().split("\n").slice(2)) {
                const [name, rest] = line.split(":");
                if (!rest)
                    continue;
                const iface = name.trim();
                if (iface === "lo" || /^(veth|docker|br-|virbr|vnet|tun|tap)/.test(iface))
                    continue;
                const f = rest.trim().split(/\s+/).map(Number);
                rx += f[0];
                tx += f[8];
            }
            const now = Date.now();
            if (root.prevNet) {
                const seconds = (now - root.prevNet.time) / 1000;
                if (seconds > 0) {
                    root.rxRate = Math.max(0, (rx - root.prevNet.rx) / seconds);
                    root.txRate = Math.max(0, (tx - root.prevNet.tx) / seconds);
                    root.rxHistory = root.push(root.rxHistory, root.rxRate);
                    root.txHistory = root.push(root.txHistory, root.txRate);
                }
            }
            root.prevNet = { rx, tx, time: now };
        }
    }
}
