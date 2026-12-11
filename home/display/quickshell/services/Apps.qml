// Apps — installed applications (from their .desktop files), search, launch.
// Depends on: services/PanelState.qml; footclient for terminal apps.
// Used by:    modules/panel/LauncherDrawer.qml.
//
// Quickshell reads the .desktop files itself (DesktopEntries) and updates the
// list when apps are installed or removed, so there's nothing to poll.
pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    // Visible apps, A–Z. (`noDisplay` entries are helpers that menus hide.)
    readonly property var all: DesktopEntries.applications.values
        .filter(app => !app.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // Apps matching `query`, best first. Ranking, higher is better:
    //   name starts with it > a word in the name starts with it >
    //   name contains it > generic name / keywords / comment contain it.
    // Empty query → everything, A–Z.
    function search(query: string): var {
        const q = query.trim().toLowerCase();
        if (q === "")
            return all;
        const scored = [];
        for (const app of all) {
            const name = app.name.toLowerCase();
            let score = 0;
            if (name.startsWith(q))
                score = 4;
            else if (name.split(/[\s\-_.]+/).some(word => word.startsWith(q)))
                score = 3;
            else if (name.includes(q))
                score = 2;
            else if ([app.genericName, app.comment].concat(Array.from(app.keywords ?? [])).some(s => (s ?? "").toLowerCase().includes(q)))
                score = 1;
            if (score > 0)
                scored.push({ app, score });
        }
        scored.sort((a, b) => b.score - a.score || a.app.name.localeCompare(b.app.name));
        return scored.map(s => s.app);
    }

    // Start an app and close the launcher. Terminal apps (htop, nvim, …) are
    // opened inside foot, since they have no window of their own.
    function launch(app: var): void {
        if (app.runInTerminal)
            Quickshell.execDetached(["footclient", "-e"].concat(Array.from(app.command)));
        else
            app.execute();
        PanelState.close();
    }

    // Icon file for an app, with a generic fallback if its theme icon is missing.
    function icon(app: var): string {
        return Quickshell.iconPath(app.icon, "application-x-executable");
    }
}
