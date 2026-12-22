import QtQuick

// Decorative falling code. It only runs while the window is active, so a
// backgrounded Studio costs nothing.
Item {
    id: root
    property color tint: "#00ff41"
    property bool running: true
    property int columnWidth: 22
    clip: true

    readonly property string glyphs: "01ｱｲｳｴｵｶｷｸｹｺｻｼｽﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑ"

    Repeater {
        model: Math.max(1, Math.floor(root.width / root.columnWidth))
        delegate: Item {
            id: col
            required property int index
            x: index * root.columnWidth
            width: root.columnWidth
            height: root.height
            readonly property int length: 8 + (index * 7) % 9
            readonly property int duration: 5000 + (index * 1373) % 6000

            Column {
                id: stream
                width: parent.width
                Repeater {
                    model: col.length
                    delegate: Text {
                        required property int index
                        width: root.columnWidth
                        horizontalAlignment: Text.AlignHCenter
                        text: root.glyphs.charAt((index * 5 + col.index * 11) % root.glyphs.length)
                        color: root.tint
                        font.family: "monospace"
                        font.pixelSize: 15
                        // The trail fades toward the top; the last glyph is the bright head.
                        opacity: (index + 1) / col.length
                    }
                }
                SequentialAnimation on y {
                    loops: Animation.Infinite
                    running: root.running && root.visible
                    PauseAnimation { duration: (col.index * 431) % 3000 }
                    NumberAnimation { from: -stream.height; to: root.height; duration: col.duration }
                }
            }
        }
    }
}
