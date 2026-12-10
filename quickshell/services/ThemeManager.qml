pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Owns the mono/blue themes. The state file (~/.config/hypr/theme.state,
// one word) is the source of truth shared with hyprland.lua, which reads it
// at boot so borders are correct with no flash. apply() is the only way
// themes change: it mutates Theme (whole shell re-tints), swaps the
// wallpaper via awww, pushes border colors via hyprctl, retints Kitty, and
// persists. The ThemeCard display is driven by cardShown.
Singleton {
    id: root

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME")
        || (Quickshell.env("HOME") + "/.config")
    readonly property string statePath: configHome + "/hypr/theme.state"
    readonly property string wallpapersDir: configHome + "/wallpapers/"

    // Border colors mirror hypr/hyprland.lua themePalettes; mono keeps the
    // previous Theme.qml defaults verbatim. Blue is sampled from blue.jpeg.
    readonly property var themes: ({
        mono: {
            label: "MONO", wallpaper: "mono.jpeg",
            bg: "#000000", surface: "#050505", elevated: "#1f1f1f",
            fg: "#d8d8d8", fgMuted: "#888888", primary: "#d0d0d0",
            white: "#ffffff",
            barBg: Qt.rgba(18/255, 18/255, 18/255, 0.90),
            cardBg: Qt.rgba(28/255, 28/255, 34/255, 0.72),
            cardBgHover: Qt.rgba(60/255, 60/255, 72/255, 0.72),
            cardBorder: Qt.rgba(1, 1, 1, 0.15),
            panelBg: Qt.rgba(12/255, 12/255, 14/255, 0.80),
            borderA: "#888888", borderB: "#FFFFFF", inactive: "#1E1E1E",
            kittyBg: "#161619"
        },
        blue: {
            label: "BLUE", wallpaper: "blue.jpeg",
            bg: "#040E1C", surface: "#08121A", elevated: "#15405F",
            fg: "#CFE4F2", fgMuted: "#6E93AD", primary: "#7FB8DC",
            white: "#EAF7FF",
            barBg: Qt.rgba(6/255, 16/255, 26/255, 0.90),
            cardBg: Qt.rgba(8/255, 32/255, 57/255, 0.72),
            cardBgHover: Qt.rgba(23/255, 76/255, 113/255, 0.72),
            cardBorder: Qt.rgba(1, 1, 1, 0.15),
            panelBg: Qt.rgba(6/255, 18/255, 30/255, 0.80),
            borderA: "#279EF3", borderB: "#AEE3FF", inactive: "#082039",
            kittyBg: "#0A141C"
        }
    })

    property string current: "mono"
    property bool cardShown: false

    readonly property string wallpaperPath: wallpapersDir + themes[current].wallpaper

    function other(name) { return name === "mono" ? "blue" : "mono" }

    function toggle() { apply(other(current), true) }

    function apply(name, showCard, withKbd) {
        if (withKbd === undefined) withKbd = true;
        if (!themes[name]) name = "mono";
        const t = themes[name];
        current = name;

        // Whole shell re-tints: Theme's properties are writable for this.
        Theme.bg = t.bg; Theme.surface = t.surface; Theme.elevated = t.elevated;
        Theme.fg = t.fg; Theme.fgMuted = t.fgMuted; Theme.primary = t.primary;
        Theme.white = t.white; Theme.barBg = t.barBg; Theme.cardBg = t.cardBg;
        Theme.cardBgHover = t.cardBgHover; Theme.cardBorder = t.cardBorder;
        Theme.panelBg = t.panelBg;

        Quickshell.execDetached(["sh", "-c",
            "printf %s " + name + " > '" + statePath + "'"]);
        Quickshell.execDetached(["awww", "img", wallpapersDir + t.wallpaper]);
        // Keyboard RGB follows the theme; the script is a no-op on battery.
        // Skipped on startup apply: autostart and the power listener already
        // light it once at boot, so only real toggles re-light here.
        if (withKbd)
            Quickshell.execDetached([configHome + "/hypr/scripts/kbd-theme.sh"]);
        // hyprctl keyword doesn't accept these nested color options in this
        // Hyprland version; hl.config via eval does (same API as hyprland.lua).
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ general = { col = { active_border = { colors = {\""
            + t.borderA + "\", \"" + t.borderB + "\" }, angle = 45 }, "
            + "inactive_border = \"" + t.inactive + "\" } } })"]);
        Quickshell.execDetached(["kitty", "@", "set-colors", "--all",
            "--configured", "background=" + t.kittyBg]);

        if (showCard) {
            cardShown = true;
            cardHideTimer.restart();
        }
    }

    // Read the persisted theme at startup; missing/invalid file -> mono.
    // Same StdioCollector pattern as Weather.qml.
    Process {
        id: stateRead
        command: ["cat", root.statePath]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const name = this.text.trim();
                root.apply(root.themes[name] ? name : "mono", false, false);
            }
        }
    }

    Timer {
        id: cardHideTimer
        interval: 2000
        onTriggered: root.cardShown = false
    }
}
