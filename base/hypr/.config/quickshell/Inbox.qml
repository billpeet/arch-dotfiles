pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Every notification that has not been dealt with. A pop-up only times out of view: the
// notification stays here with its buttons working, until it is dismissed or its app withdraws it.
Singleton {
    id: root
    readonly property int limit: 50
    readonly property var all: server.trackedNotifications.values
    readonly property var popups: all.filter(n => showing[n.id])
    readonly property var history: all.filter(n => !passing(n)).reverse()
    readonly property int unread: history.filter(n => fresh[n.id]).length
    property alias quiet: kept.quiet
    // Set while the list is on screen. New ones then go straight into it.
    property bool reading: false
    // By notification id.
    property var showing: ({})
    property var fresh: ({})
    readonly property var times: JSON.parse(kept.times)

    // Feedback such as "Power profile: balanced" is not worth keeping.
    function tag(n) { return n.hints["x-canonical-private-synchronous"] ?? ""; }
    function passing(n) { return n.transient || tag(n) !== ""; }
    function since(n) { return times[n.id] ?? 0; }

    function mark(map, id, on) {
        const copy = Object.assign({}, map);
        if (on) copy[id] = true;
        else delete copy[id];
        return copy;
    }
    function arrived(n) {
        const now = { [n.id]: Date.now() };
        for (const other of all) if (other !== n) now[other.id] = times[other.id];
        kept.times = JSON.stringify(now);
        const loud = !quiet || n.urgency === NotificationUrgency.Critical;
        if (reading && !passing(n)) return;
        fresh = mark(fresh, n.id, true);
        if (loud) showing = mark(showing, n.id, true);
        else if (passing(n)) Qt.callLater(() => n.expire());
    }
    // The pop-up has been up for long enough.
    function timedOut(n) {
        if (passing(n)) n.expire();
        else showing = mark(showing, n.id, false);
    }
    function clear() { for (const n of [...history]) n.dismiss(); }

    onReadingChanged: if (reading) {
        fresh = ({});
        showing = ({});
        for (const n of [...all]) if (passing(n)) n.expire();
    }

    PersistentProperties {
        id: kept
        reloadableId: "inbox"
        property bool quiet: false
        // Text, because objects do not survive a reload.
        property string times: "{}"
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            // Already shown before the bar was reloaded.
            if (n.lastGeneration) return;
            // A newer message with the same tag replaces the older one.
            if (root.tag(n))
                for (const old of [...root.all]) if (old !== n && root.tag(old) === root.tag(n)) old.dismiss();
            for (const old of root.history.slice(root.limit - 1)) old.dismiss();
            root.arrived(n);
        }
    }

    // An app can change a notification it sent earlier, which Quickshell does not announce.
    Instantiator {
        model: server.trackedNotifications
        delegate: Connections {
            required property var modelData
            target: modelData
            function onSummaryChanged() { root.arrived(modelData); }
            function onBodyChanged() { root.arrived(modelData); }
        }
        onObjectRemoved: (index, object) => {
            const id = object.modelData?.id;
            if (id === undefined) return;
            root.showing = root.mark(root.showing, id, false);
            root.fresh = root.mark(root.fresh, id, false);
        }
    }
}
