pragma Singleton
import Quickshell

// Which panel is open, and on which screen. Only one is open at a time.
Singleton {
    property string open: ""
    property var screen: null

    function toggle(name, onScreen) {
        if (open === name && screen === onScreen) return close();
        screen = onScreen;
        open = name;
    }
    function close() { open = ""; }
}
