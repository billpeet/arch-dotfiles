pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// The apps in the dock: the pinned ones, then any others with a window open.
// An app is known by the name of its .desktop file, or its window class if it has none.
Singleton {
    id: root
    readonly property var installed: DesktopEntries.applications.values
    readonly property var pinned: installed.length ? kept.pinned.filter(id => DesktopEntries.byId(id)) : []
    readonly property var windows: {
        const found = {};
        for (const w of Hyprland.toplevels.values) {
            const name = w.wayland?.appId || w.lastIpcObject?.class;
            if (!name) continue;
            const id = idFor(name);
            found[id] = [...(found[id] ?? []), w];
        }
        return found;
    }
    readonly property var all: [...pinned, ...Object.keys(windows).filter(id => !pinned.includes(id))]
    // Apps that have been started but have no window yet.
    property var starting: ({})
    // Window addresses, the last used first.
    property var recent: []

    function entry(id) { return installed.length ? DesktopEntries.byId(id) : null; }
    function title(id) { return entry(id)?.name ?? id; }

    // Most apps name their windows after their .desktop file or set StartupWMClass. For the rest,
    // try the last part of the name, then the program.
    function idFor(name) {
        if (!installed.length) return name;
        const known = DesktopEntries.heuristicLookup(name);
        if (known) return known.id;
        const last = text => text.split(/[./]/).pop().toLowerCase();
        const short = last(name);
        return (installed.find(e => last(e.id) === short) ?? installed.find(e => last(e.command[0] ?? "") === short))?.id ?? name;
    }

    function launch(id, action) {
        const app = entry(id);
        if (!app) return;
        const command = [...(action ?? app).command];
        Quickshell.execDetached({
            command: app.runInTerminal ? ["ghostty", "-e", ...command] : command,
            workingDirectory: app.workingDirectory
        });
        if (windows[id]) return;
        starting = Object.assign({}, starting, { [id]: true });
        giveUp.restart();
    }
    // Start the app, or go to the window used last. Again goes to its next window.
    function activate(id) {
        const open = windows[id];
        if (!open) return launch(id);
        const at = open.indexOf(Hyprland.activeToplevel);
        if (at >= 0) return open.length > 1 ? focus(open[(at + 1) % open.length]) : undefined;
        const age = w => recent.includes(w.address) ? recent.indexOf(w.address) : recent.length;
        focus([...open].sort((a, b) => age(a) - age(b))[0]);
    }
    function focus(w) {
        const which = `window = "address:0x${w.address}"`;
        // Bring a hidden window to this desktop.
        if (w.workspace?.name.startsWith("special:") && Hyprland.focusedWorkspace)
            Hyprland.dispatch(`hl.dsp.window.move({ ${which}, workspace = ${Hyprland.focusedWorkspace.id}, follow = false })`);
        Hyprland.dispatch(`hl.dsp.focus({ ${which} })`);
        Hyprland.dispatch(`hl.dsp.window.alter_zorder({ ${which}, mode = "top" })`);
    }
    function close(id) {
        for (const w of windows[id] ?? []) Hyprland.dispatch(`hl.dsp.window.close({ window = "address:0x${w.address}" })`);
    }

    function pin(id, on) {
        kept.pinned = on ? [...kept.pinned, id] : kept.pinned.filter(p => p !== id);
        file.writeAdapter();
    }
    // Put a pinned app where another one is. Call save() once it is where it should be.
    function move(id, other) {
        const list = kept.pinned.filter(p => p !== id);
        const after = pinned.indexOf(other) > pinned.indexOf(id);
        list.splice(list.indexOf(other) + (after ? 1 : 0), 0, id);
        kept.pinned = list;
    }
    function save() { file.writeAdapter(); }

    onWindowsChanged: {
        const waiting = {};
        for (const id in starting) if (!windows[id]) waiting[id] = true;
        if (Object.keys(waiting).length < Object.keys(starting).length) starting = waiting;
    }
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            const address = Hyprland.activeToplevel?.address;
            if (address) root.recent = [address, ...root.recent.filter(a => a !== address)].slice(0, 50);
        }
    }
    Timer { id: giveUp; interval: 10000; onTriggered: root.starting = {} }

    FileView {
        id: file
        path: Quickshell.shellPath("dock.json")
        blockLoading: true
        JsonAdapter {
            id: kept
            property list<string> pinned: []
        }
    }
}
