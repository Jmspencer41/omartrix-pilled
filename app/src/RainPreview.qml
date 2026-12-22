import QtQuick
import "glyphsets.js" as GlyphSets

// The wallpaper's own shader, drawn small, driven by the same settings. What
// you see here is what the desktop shows, minus the effects that depend on the
// machine (CPU, battery, notifications) and the clock reveal.
Item {
    id: root
    property bool running: true
    clip: true

    readonly property var cfg: backend.settings
    function opt(k, d) { return cfg[k] !== undefined ? cfg[k] : d }
    function hex(h, d) {
        h = (h || d).replace("#", "")
        return Qt.vector4d(parseInt(h.substr(0, 2), 16) / 255, parseInt(h.substr(2, 2), 16) / 255, parseInt(h.substr(4, 2), 16) / 255, 1)
    }

    readonly property var glyphList: Array.from(new Set(Array.from(GlyphSets.charsFor(cfg))))
    readonly property int cw: 40
    readonly property int ch: 54
    readonly property int acols: Math.min(16, Math.max(1, glyphList.length))
    readonly property int arows: Math.max(1, Math.ceil(glyphList.length / acols))
    // The strip is short, so its glyphs are drawn smaller to show a fuller trail.
    readonly property real previewScale: 0.6
    readonly property real dpr: Screen.devicePixelRatio

    Rectangle { anchors.fill: parent; color: "black" }

    Item {
        id: atlasItem
        width: root.acols * root.cw; height: root.arows * root.ch
        visible: false
        Repeater {
            model: root.glyphList
            Text {
                required property string modelData
                required property int index
                x: (index % root.acols) * root.cw; y: Math.floor(index / root.acols) * root.ch
                width: root.cw; height: root.ch
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: modelData; color: "white"
                font.family: root.opt("font", "Noto Sans Mono CJK JP"); font.pixelSize: 40
            }
        }
    }
    ShaderEffectSource {
        id: atlasTex
        sourceItem: atlasItem; hideSource: true; live: false; smooth: true
        Component.onCompleted: scheduleUpdate()
    }
    onGlyphListChanged: Qt.callLater(atlasTex.scheduleUpdate)

    // The clock reveal isn't previewed; the shader still wants a mask.
    Item { id: emptyMask; width: 4; height: 4; visible: false }
    ShaderEffectSource { id: maskSource; sourceItem: emptyMask; hideSource: true; live: false }

    property real t: 0
    FrameAnimation {
        running: root.running && root.visible
        onTriggered: root.t += frameTime * root.opt("timeScale", 1.0)
    }

    ShaderEffect {
        objectName: "previewShader"
        anchors.fill: parent
        property vector2d res: Qt.vector2d(width * root.dpr, height * root.dpr)
        property real time: root.t
        property real cellW: root.opt("size", 1.0) * 20 * root.previewScale * root.dpr
        property real cellH: root.opt("size", 1.0) * 27 * root.previewScale * root.dpr
        property real atlasCols: root.acols
        property real atlasRows: root.arows
        property real glyphCount: root.glyphList.length
        property real density: root.opt("density", 0.85)
        property real tail: root.opt("tail", 1.0)
        property real speed: root.opt("speed", 1.0)
        property real flicker: root.opt("flicker", 2.0)
        property real head: root.opt("head", 1.0)
        property real glow: root.opt("glow", 0.6)
        property real scan: root.opt("scanlines", 0.0)
        property real accentPct: root.opt("accentPct", 0.1)
        property real layers: root.opt("depth", true) ? 3 : 1
        property real reveal: 0
        property real burst: 0
        property real glitch: root.opt("glitch", 0) * 0.5
        property real glitchSeed: 7
        property real alert: 0
        property real textStrength: root.opt("revealStrength", 0.5)
        property real crtCurve: root.opt("crtCurve", false) ? 1 : 0
        property real crtFringe: root.opt("crtFringe", 0)
        property real crtVignette: root.opt("crtVignette", 0)
        property real direction: Math.max(0, ["down", "up", "left", "right"].indexOf(root.opt("direction", "down")))
        property vector4d baseColor: root.hex(root.opt("color", ""), "00ff41")
        property vector4d accentA: root.hex(root.opt("accentA", ""), "ff1744")
        property vector4d accentB: root.hex(root.opt("accentB", ""), "1e90ff")
        property vector4d alertColor: root.hex(root.opt("alertColor", ""), "ff1744")
        property variant atlas: atlasTex
        property variant maskTex: maskSource
        fragmentShader: "qrc:/rain.frag.qsb"
    }
}
