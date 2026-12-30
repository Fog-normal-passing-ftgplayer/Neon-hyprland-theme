import QtQuick

QtObject {
    readonly property color bg: "#07070e"
    readonly property color panel: "#0b0b16"
    readonly property color panelGlass: "#10101f"
    readonly property color card: "#131328"
    readonly property color border: "#252546"

    readonly property color cyan: "#00f0ff"
    readonly property color magenta: "#ff2bd6"
    readonly property color purple: "#a855f7"
    readonly property color lime: "#39ff14"
    readonly property color amber: "#ffb800"

    readonly property color text: "#e8f7ff"
    readonly property color dim: "#7d8ab5"
    readonly property color faint: "#454b70"

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string fontUi: "CaskaydiaCove Nerd Font"

    // Linear blend between two colors (t clamped to 0..1)
    function mix(a, b, t) {
        var k = Math.max(0, Math.min(1, t));
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1);
    }
    // Audio-reactive neon ramp: cyan -> purple -> magenta
    function spectrum(v) {
        var k = Math.max(0, Math.min(1, v));
        return k < 0.5 ? mix(cyan, purple, k * 2) : mix(purple, magenta, (k - 0.5) * 2);
    }
}
