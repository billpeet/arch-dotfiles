import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.shell as Shell

PlasmoidItem {
    id: gap
    // Plasma reserves the panel thickness, excluding its normal floating margins.
    // A 78 px reservation therefore fits a 62 px dock with two 8 px gaps.
    readonly property int inset: 8
    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Layout.preferredWidth: 0
    Layout.maximumWidth: 0
    readonly property var view: Window.window
    // Resolve the view once after attaching. Its children change during layout.
    property var surface: null
    onViewChanged: Qt.callLater(attachPanel)
    Component.onCompleted: Qt.callLater(attachPanel)
    function attachPanel() {
        surface = null
        if (!view || !view.contentItem) return
        for (const child of view.contentItem.children) {
            if ("floatingnessTarget" in child && "touchingWindowDirect" in child
                    && "fixedTopFloatingPadding" in child && "containment" in child) {
                surface = child
                return
            }
        }
    }
    // Follow the same frame that Plasma uses to centre the panel contents.
    readonly property var holder: surface?.containment?.parent ?? null
    readonly property var frame: holder?.anchors.centerIn ?? null
    readonly property bool enabledHere: !!(view && surface && holder && frame && surface.bottomEdge
        && surface.floating && surface.isTransparent && frame.parent === surface
        && view.visibilityMode === Shell.Panel.NormalPanel && view.thickness >= 48)
    readonly property int innerHeight: enabledHere ? view.thickness - 2 * inset : 0

    Binding {
        target: gap.surface
        property: "touchingWindowDirect"
        when: gap.enabledHere
        value: false
        restoreMode: Binding.RestoreBindingOrValue
    }
    Binding {
        target: gap.frame
        property: "height"
        when: gap.enabledHere
        value: gap.innerHeight
        restoreMode: Binding.RestoreBindingOrValue
    }
    Binding {
        target: gap.frame
        property: "y"
        when: gap.enabledHere
        value: gap.enabledHere ? gap.surface.height - gap.innerHeight - gap.inset : 0
        restoreMode: Binding.RestoreBindingOrValue
    }
    Binding {
        target: gap.holder
        property: "height"
        when: gap.enabledHere
        value: gap.innerHeight
        restoreMode: Binding.RestoreBindingOrValue
    }
}
