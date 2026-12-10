import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import "../services"

// Theme switch display card. Drops in from the top when SUPER+V toggles
// the theme (ThemeManager.toggle), shows both wallpapers side by side,
// and a sliding highlight (BarWorkspaces-style) moves to the active one.
PanelWindow {
    id: root

    readonly property bool shown: ThemeManager.cardShown && !LockState.locked

    // Focused monitor, falling back to the first screen.
    readonly property var targetScreen: {
        const fm = Hyprland.focusedMonitor;
        const screens = Quickshell.screens;
        if (fm) {
            for (let i = 0; i < screens.length; ++i) {
                const m = Hyprland.monitorFor(screens[i]);
                if (m && m.name === fm.name) return screens[i];
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }

    screen: targetScreen
    anchors.top: true
    margins.top: Theme.barHeight + 6
    // PanelWindow anchors have no horizontalCenter; center like Osd does.
    margins.left: Math.round(((root.screen ? root.screen.width : 0) - implicitWidth) / 2)
    implicitWidth: 440
    implicitHeight: 196
    color: "transparent"
    visible: shown || drop > 0.004
    exclusiveZone: 0
    WlrLayershell.namespace: "quickshell-theme"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    property real drop: 0
    onShownChanged: {
        dropAnim.stop();
        dropAnim.to = shown ? 1 : 0;
        dropAnim.duration = shown ? 240 : 180;
        dropAnim.easing.type = shown ? Easing.OutBack : Easing.InCubic;
        dropAnim.start();
    }
    NumberAnimation {
        id: dropAnim
        target: root
        property: "drop"
    }

    BackgroundEffect.blurRegion: Region { item: shell }

    Rectangle {
        id: shell
        width: root.implicitWidth
        height: root.implicitHeight
        // Drop in from above the top edge; OutBack overshoot reads as a bounce.
        y: (1 - root.drop) * -(height + 12)
        radius: Theme.radius
        color: Theme.panelBg
        border.width: 1
        border.color: Theme.cardBorder
        clip: true
        opacity: Math.max(0, root.drop)

        StyledText {
            id: title
            x: 16
            y: 12
            text: "Theme"
            color: Theme.fgMuted
            font.pixelSize: 11
            font.letterSpacing: 1.2
        }
        StyledText {
            id: currentLabel
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 12
            text: ThemeManager.themes[ThemeManager.current].label
            color: Theme.primary
            font.pixelSize: 11
            font.letterSpacing: 1.2
        }

        Row {
            id: previews
            anchors.horizontalCenter: parent.horizontalCenter
            y: 32
            spacing: 12

            Repeater {
                model: ["mono", "blue"]
                delegate: Item {
                    required property var modelData
                    readonly property bool active: ThemeManager.current === modelData
                    width: 196
                    height: 138

                    Rectangle {
                        width: parent.width
                        height: 100
                        radius: 6
                        clip: true
                        color: Theme.elevated
                        Image {
                            anchors.fill: parent
                            source: "file://" + ThemeManager.wallpapersDir + ThemeManager.themes[modelData].wallpaper
                            fillMode: Image.PreserveAspectCrop
                            smooth: true
                            asynchronous: true
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            color: "transparent"
                            border.width: active ? 2 : 1
                            border.color: active ? Theme.primary : Qt.rgba(1, 1, 1, 0.12)
                        }
                    }

                    StyledText {
                        y: 106
                        text: ThemeManager.themes[modelData].label
                        color: active ? Theme.white : Theme.fgMuted
                        font.pixelSize: 12
                        font.letterSpacing: 1.0
                    }
                    Rectangle {
                        y: 108
                        x: parent.width - width
                        width: 64
                        height: 5
                        radius: 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: ThemeManager.themes[modelData].borderA }
                            GradientStop { position: 1; color: ThemeManager.themes[modelData].borderB }
                        }
                        opacity: active ? 1 : 0.45
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                    }
                }
            }
        }

        // Sliding highlight around the active preview (BarWorkspaces pattern).
        Rectangle {
            id: highlight
            z: -1
            readonly property Item target: {
                for (let i = 0; i < previews.children.length; ++i) {
                    const c = previews.children[i];
                    if (c.modelData === ThemeManager.current) return c;
                }
                return null;
            }
            x: target ? previews.x + target.x - 6 : 0
            y: previews.y - 6
            width: target ? target.width + 12 : 0
            height: 150
            radius: 8
            color: "transparent"
            border.width: 1
            border.color: Theme.primary
            visible: target !== null
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }
    }
}
