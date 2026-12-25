import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQuick.Effects

ApplicationWindow {
    id: win
    width: 980
    height: 700
    minimumWidth: 700
    minimumHeight: 480
    visible: true
    title: "Omartrix Studio"
    color: theme.background

    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: theme.background
    Material.foreground: theme.foreground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft
    // Bare keys must not fire while the user is typing in a field.
    readonly property bool typing: win.activeFocusItem !== null && win.activeFocusItem.hasOwnProperty("cursorPosition")
    property int section: 0

    readonly property var sections: [
        qsTr("Characters"), qsTr("Look"), qsTr("Colors & pills"), qsTr("Effects"),
        qsTr("Reactions"), qsTr("Performance"), qsTr("Random & profiles"), qsTr("Engine")
    ]

    Shortcut { sequence: "?"; enabled: !win.typing; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Q"; enabled: !win.typing; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "Up"; enabled: !win.typing; onActivated: win.section = Math.max(0, win.section - 1) }
    Shortcut { sequence: "Down"; enabled: !win.typing; onActivated: win.section = Math.min(win.sections.length - 1, win.section + 1) }
    Shortcut { sequence: "1"; enabled: !win.typing; onActivated: win.section = 0 }
    Shortcut { sequence: "2"; enabled: !win.typing; onActivated: win.section = 1 }
    Shortcut { sequence: "3"; enabled: !win.typing; onActivated: win.section = 2 }
    Shortcut { sequence: "4"; enabled: !win.typing; onActivated: win.section = 3 }
    Shortcut { sequence: "5"; enabled: !win.typing; onActivated: win.section = 4 }
    Shortcut { sequence: "6"; enabled: !win.typing; onActivated: win.section = 5 }
    Shortcut { sequence: "7"; enabled: !win.typing; onActivated: win.section = 6 }
    Shortcut { sequence: "8"; enabled: !win.typing; onActivated: win.section = 7 }
    onClosing: backend.flush()

    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Sidebar
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 210
                color: Qt.darker(theme.background, 1.3)

                RainBackdrop {
                    anchors.fill: parent
                    tint: theme.accent
                    opacity: 0.16
                    running: win.active
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4

                    Label {
                        id: title
                        text: "OMARTRIX"; font.bold: true; font.pixelSize: 18; font.letterSpacing: 4
                        color: theme.accent; Layout.bottomMargin: 14
                        // A slow glow, like a phosphor screen idling.
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true; shadowColor: theme.accent; shadowBlur: 1.0
                            shadowOpacity: titleGlow.value
                        }
                        SequentialAnimation {
                            running: win.active; loops: Animation.Infinite
                            NumberAnimation { target: titleGlow; property: "value"; to: 1.0; duration: 1800; easing.type: Easing.InOutSine }
                            NumberAnimation { target: titleGlow; property: "value"; to: 0.35; duration: 1800; easing.type: Easing.InOutSine }
                        }
                        QtObject { id: titleGlow; property real value: 0.6 }
                    }
                    Repeater {
                        model: win.sections
                        delegate: Button {
                            id: navBtn
                            required property string modelData
                            required property int index
                            objectName: "nav-" + index
                            Layout.fillWidth: true
                            text: modelData
                            flat: win.section !== index
                            highlighted: win.section === index
                            focusPolicy: Qt.NoFocus
                            Material.roundedScale: theme.radius
                            onClicked: win.section = index
                            contentItem: Label {
                                text: navBtn.text
                                font: navBtn.font
                                color: win.section === navBtn.index ? theme.accentForeground : theme.foreground
                                horizontalAlignment: Text.AlignLeft
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                    Label {
                        Layout.fillWidth: true
                        text: backend.engineRunning ? qsTr("Engine running") : qsTr("Engine stopped")
                        color: backend.engineRunning ? theme.colors.green : theme.colors.red
                        font.pixelSize: 12
                    }
                    Label { Layout.fillWidth: true; text: qsTr("Changes apply live"); color: theme.colors.muted; font.pixelSize: 12 }
                }
            }

            // Pages
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Rectangle {
                    visible: backend.error !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: errorLabel.implicitHeight + 16
                    color: theme.colors.red
                    Label { id: errorLabel; anchors.fill: parent; anchors.margins: 8; text: backend.error; color: theme.accentForeground; wrapMode: Text.Wrap }
                }

                // What the wallpaper looks like with the current settings.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 150
                    Layout.leftMargin: 24; Layout.rightMargin: 24; Layout.topMargin: 16
                    color: "black"
                    radius: theme.radius
                    border.color: theme.colors.selection
                    RainPreview {
                        objectName: "livePreview"
                        anchors.fill: parent; anchors.margins: 1
                        running: win.active
                    }
                    Label {
                        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 8
                        text: qsTr("Live preview")
                        font.pixelSize: 11; font.letterSpacing: 1
                        color: theme.accent
                    }
                }

                StackLayout {
                    id: pages
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: win.section
                    Connections {
                        target: win
                        function onSectionChanged() { pageIn.restart() }
                    }
                    ParallelAnimation {
                        id: pageIn
                        NumberAnimation { target: pages; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
                        NumberAnimation { target: pages; property: "Layout.topMargin"; from: 14; to: 0; duration: 260; easing.type: Easing.OutCubic }
                    }

                    // 1 Characters
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 20
                                Label { text: qsTr("Characters"); font.pixelSize: 22; font.bold: true }
                                OptChoice { label: qsTr("Character set"); key: "preset"; fallback: "katakana"
                                    options: [
                                        { text: qsTr("Katakana"), value: "katakana" }, { text: qsTr("Binary"), value: "binary" },
                                        { text: qsTr("Hex"), value: "hex" }, { text: qsTr("Alphabet"), value: "alphabet" },
                                        { text: qsTr("Mixed code"), value: "code" }, { text: qsTr("Braille"), value: "braille" },
                                        { text: qsTr("Runes"), value: "runes" }, { text: qsTr("Custom"), value: "custom" } ] }
                                OptText { objectName: "customChars"; visible: backend.settings.preset === "custom"
                                    label: qsTr("Your own characters"); key: "chars"
                                    placeholder: qsTr("Type the characters that will fall. Katakana is used while this is empty.") }
                            } } }

                    // 2 Look
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 16
                                Label { text: qsTr("Look"); font.pixelSize: 22; font.bold: true }
                                OptSlider { label: qsTr("Density"); key: "density"; from: 0.1; to: 1; step: 0.05; fallback: 0.85 }
                                OptSlider { label: qsTr("Tail length"); key: "tail"; from: 0.3; to: 3; step: 0.1; fallback: 1 }
                                OptChoice { objectName: "direction"; label: qsTr("Rain falls"); key: "direction"; fallback: "down"
                                    options: [ { text: qsTr("Down"), value: "down" }, { text: qsTr("Up"), value: "up" },
                                               { text: qsTr("Left"), value: "left" }, { text: qsTr("Right"), value: "right" } ] }
                                OptSlider { label: qsTr("Speed"); key: "speed"; from: 0.2; to: 3; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Glyph size"); key: "size"; from: 0.5; to: 2; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Glow"); key: "glow"; from: 0; to: 2; step: 0.1; fallback: 0.6 }
                                OptSlider { label: qsTr("Head brightness"); key: "head"; from: 0; to: 1; step: 0.05; fallback: 1 }
                                OptSlider { label: qsTr("Flicker"); key: "flicker"; from: 0; to: 14; step: 1; fallback: 2 }
                                OptSlider { label: qsTr("Accent columns"); key: "accentPct"; from: 0; to: 0.5; step: 0.02; fallback: 0.1 }
                                OptSwitch { label: qsTr("Depth layers"); hint: qsTr("Far, middle and near rain with parallax."); key: "depth" }
                                Label { text: qsTr("CRT look"); font.bold: true; color: theme.accent; Layout.topMargin: 10 }
                                OptSlider { label: qsTr("Vignette"); key: "crtVignette"; from: 0; to: 1; step: 0.05; fallback: 0 }
                                OptSlider { label: qsTr("Scanlines"); key: "scanlines"; from: 0; to: 0.5; step: 0.05; fallback: 0 }
                                OptSlider { label: qsTr("Color fringing"); key: "crtFringe"; from: 0; to: 1; step: 0.05; fallback: 0 }
                                OptSwitch { label: qsTr("Screen curve"); hint: qsTr("Bends the picture like curved glass. Windows stay flat, so it suits an empty desktop best."); key: "crtCurve"; fallback: false }
                            } } }

                    // 3 Colors & pills
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 20
                                Label { text: qsTr("Colors & pills"); font.pixelSize: 22; font.bold: true }
                                Label { text: qsTr("A pill recolors the rain and the whole desktop theme together."); color: theme.colors.muted; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                RowLayout { spacing: 16
                                    Repeater {
                                        model: [ { name: qsTr("Green pill"), id: "green", c: "#00ff41" },
                                                 { name: qsTr("Red pill"), id: "red", c: "#ff1744" },
                                                 { name: qsTr("Blue pill"), id: "blue", c: "#1e90ff" } ]
                                        delegate: Button {
                                            required property var modelData
                                            objectName: "pill-" + modelData.id
                                            id: pillCard
                                            readonly property bool selected: backend.settings.pill === modelData.id
                                            implicitWidth: 150; implicitHeight: 96
                                            focusPolicy: Qt.NoFocus
                                            Material.roundedScale: theme.radius
                                            hoverEnabled: true
                                            scale: hovered ? 1.06 : 1
                                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                            onClicked: backend.applyPill(modelData.id)
                                            background: Rectangle {
                                                radius: theme.radius; color: Qt.rgba(0, 0, 0, 0.5)
                                                border.width: pillCard.selected ? 3 : 1
                                                border.color: modelData.c
                                                layer.enabled: pillCard.selected || pillCard.hovered
                                                layer.effect: MultiEffect {
                                                    shadowEnabled: true; shadowColor: modelData.c; shadowBlur: 1.0
                                                    shadowOpacity: pillCard.selected ? 0.9 : 0.5
                                                }
                                            }
                                            contentItem: ColumnLayout {
                                                Rectangle { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20; color: modelData.c }
                                                Label { Layout.alignment: Qt.AlignHCenter; text: modelData.name; color: modelData.c; font.bold: true }
                                            }
                                        }
                                    }
                                }
                                OptText { label: qsTr("Custom rain color"); key: "color"; placeholder: qsTr("A hex color such as 00ff41. The pills set this for you.") }
                                OptSwitch { label: qsTr("Night shift"); hint: qsTr("Shifts the rain toward amber in the evening and at night."); key: "nightShift"; fallback: false }
                            } } }

                    // 4 Effects
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 18
                                Label { text: qsTr("Effects"); font.pixelSize: 22; font.bold: true }
                                OptSlider { label: qsTr("Glitch bursts"); key: "glitch"; from: 0; to: 1; step: 0.05; fallback: 0 }
                                OptChoice { label: qsTr("The rain spells out"); key: "reveal"; fallback: "off"
                                    options: [ { text: qsTr("Nothing"), value: "off" }, { text: qsTr("The time"), value: "clock" },
                                               { text: qsTr("A message"), value: "message" }, { text: qsTr("Both"), value: "both" } ] }
                                OptText { objectName: "messageText"; label: qsTr("Message"); key: "message"; upper: true; placeholder: qsTr("Short text works best.")
                                    visible: backend.settings.reveal === "message" || backend.settings.reveal === "both" }
                                OptSwitch { objectName: "revealForever"; label: qsTr("Always on")
                                    hint: qsTr("Keep it on screen all the time. With both selected, it switches between the time and the message.")
                                    key: "revealForever"; fallback: false
                                    visible: backend.settings.reveal !== undefined && backend.settings.reveal !== "off" }
                                OptSlider { objectName: "revealStrength"; label: qsTr("Text strength"); key: "revealStrength"; from: 0.1; to: 1; step: 0.05; fallback: 0.5
                                    visible: backend.settings.reveal !== undefined && backend.settings.reveal !== "off" }
                                OptChoice { label: backend.settings.revealForever === true ? qsTr("Switch every") : qsTr("How often"); key: "revealEvery"; fallback: 60
                                    options: [ { text: qsTr("10 seconds"), value: 10 }, { text: qsTr("30 seconds"), value: 30 }, { text: qsTr("1 minute"), value: 60 },
                                               { text: qsTr("5 minutes"), value: 300 }, { text: qsTr("15 minutes"), value: 900 } ] }
                                OptChoice { label: qsTr("How long it stays"); key: "revealHold"; fallback: 4
                                    visible: backend.settings.revealForever !== true
                                    options: [ { text: qsTr("2 seconds"), value: 2 }, { text: qsTr("4 seconds"), value: 4 }, { text: qsTr("8 seconds"), value: 8 } ] }
                            } } }

                    // 5 Reactions
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 18
                                Label { text: qsTr("Reactions"); font.pixelSize: 22; font.bold: true }
                                OptSwitch { label: qsTr("CPU load"); hint: qsTr("The rain speeds up and thickens when the processor is busy."); key: "reactCpu" }
                                OptSlider { label: qsTr("CPU strength"); key: "cpuGain"; from: 0.2; to: 4; step: 0.1; fallback: 1.5 }
                                OptSwitch { label: qsTr("Low battery"); hint: qsTr("The rain pulses red when the battery is low and not charging."); key: "reactBattery" }
                                OptSlider { label: qsTr("Battery threshold"); key: "batteryLow"; from: 5; to: 60; step: 5; fallback: 20 }
                                OptSwitch { label: qsTr("Notifications"); hint: qsTr("A notification sends a burst through the rain."); key: "reactNotify" }
                            } } }

                    // 6 Performance
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 18
                                Label { text: qsTr("Performance"); font.pixelSize: 22; font.bold: true }
                                OptChoice { label: qsTr("Frame rate"); key: "fps"; fallback: 0
                                    options: [ { text: qsTr("Match display"), value: 0 }, { text: qsTr("60 fps"), value: 60 }, { text: qsTr("30 fps"), value: 30 } ] }
                                OptSwitch { label: qsTr("Pause behind a fullscreen window"); hint: qsTr("The rain keeps running in the gaps between windows."); key: "pauseFullscreen" }
                                OptSwitch { label: qsTr("Pause while locked"); key: "pauseLocked" }
                            } } }

                    // 7 Random and profiles
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 16
                                Label { text: qsTr("Random"); font.pixelSize: 22; font.bold: true }
                                Label { text: qsTr("Rolls a new look: pill, characters, rain and CRT. Reactions, performance and the reveal text are never touched."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                RowLayout { spacing: 12
                                    Button { id: randomButton; objectName: "randomize"; text: qsTr("Randomize now"); highlighted: true; enabled: backend.cliAvailable; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.randomLook()
                                        contentItem: Label { text: randomButton.text; font: randomButton.font; color: theme.accentForeground; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                                    Button { objectName: "undoRandom"; text: qsTr("Undo"); flat: true; enabled: backend.cliAvailable; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.undoRandom() }
                                }
                                OptSlider { objectName: "randomVariance"; label: qsTr("How wild"); key: "randomVariance"; from: 0; to: 1; step: 0.05; fallback: 0.6 }
                                Label { text: qsTr("Low keeps the characters and pill and nudges the sliders. High changes them too and throws the sliders anywhere."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                Label { text: qsTr("Keep these as they are"); font.pixelSize: 14; font.bold: true }
                                Flow { Layout.fillWidth: true; spacing: 8
                                    Repeater {
                                        model: [ { id: "colors", name: qsTr("Pill and colors") }, { id: "characters", name: qsTr("Characters") }, { id: "rain", name: qsTr("Rain") }, { id: "crt", name: qsTr("CRT look") } ]
                                        delegate: CheckBox {
                                            required property var modelData
                                            objectName: "lock-" + modelData.id
                                            text: modelData.name
                                            focusPolicy: Qt.NoFocus
                                            checked: (backend.settings.randomLock || []).indexOf(modelData.id) >= 0
                                            onToggled: {
                                                const now = (backend.settings.randomLock || []).slice()
                                                const at = now.indexOf(modelData.id)
                                                if (checked && at < 0) now.push(modelData.id)
                                                if (!checked && at >= 0) now.splice(at, 1)
                                                backend.setValue("randomLock", now)
                                            }
                                        }
                                    }
                                }
                                OptChoice { objectName: "randomEvery"; label: qsTr("Change the look by itself"); key: "randomEvery"; fallback: "off"
                                    options: [ { text: qsTr("Never"), value: "off" }, { text: qsTr("At login"), value: "login" }, { text: qsTr("Daily"), value: "daily" },
                                               { text: qsTr("Weekly"), value: "weekly" }, { text: qsTr("Monthly"), value: "monthly" } ] }
                                Label { visible: (backend.settings.randomEvery || "off") !== "off"; text: qsTr("A new pill and look are picked on that schedule while the engine is running. Anything you keep above stays put."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }

                                Label { text: qsTr("Profiles"); font.pixelSize: 22; font.bold: true; Layout.topMargin: 16 }
                                RowLayout { Layout.fillWidth: true; spacing: 12
                                    TextField { id: profileName; objectName: "profileName"; Layout.fillWidth: true; placeholderText: qsTr("Name for the current look"); Material.roundedScale: theme.radius
                                        onAccepted: saveButton.clicked() }
                                    Button { id: saveButton; objectName: "saveProfile"; text: qsTr("Save"); highlighted: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius
                                        onClicked: { backend.saveProfile(profileName.text); profileName.text = "" }
                                        contentItem: Label { text: saveButton.text; font: saveButton.font; color: theme.accentForeground; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                                }
                                Label { visible: backend.profiles.length === 0; text: qsTr("No saved profiles yet."); color: theme.colors.muted }
                                Repeater {
                                    model: backend.profiles
                                    delegate: RowLayout {
                                        required property string modelData
                                        Layout.fillWidth: true; spacing: 8
                                        Label { text: modelData; Layout.fillWidth: true; elide: Text.ElideRight }
                                        Button { objectName: "load-" + modelData; text: qsTr("Load"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.loadProfile(modelData) }
                                        Button { objectName: "delete-" + modelData; text: qsTr("Delete"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.deleteProfile(modelData) }
                                    }
                                }
                            } } }

                    // 8 Engine
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 20
                                Label { text: qsTr("Engine"); font.pixelSize: 22; font.bold: true }
                                Label { objectName: "engineState"; text: backend.engineRunning ? qsTr("The rain engine is running.") : qsTr("The rain engine is stopped."); wrapMode: Text.Wrap; Layout.fillWidth: true }
                                Label { visible: !backend.cliAvailable; text: qsTr("The omartrix command was not found, so engine and pill controls are unavailable."); color: theme.colors.red; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                RowLayout { spacing: 12
                                    Button { objectName: "startEngine"; text: qsTr("Start"); highlighted: !backend.engineRunning; enabled: !backend.engineRunning; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.startEngine() }
                                    Button { objectName: "stopEngine"; text: qsTr("Stop"); enabled: backend.engineRunning; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.stopEngine() }
                                }
                                Label { text: qsTr("Terminal screensaver"); font.pixelSize: 16; font.bold: true; Layout.topMargin: 8 }
                                OptSwitch { objectName: "screensaverSwitch"; label: qsTr("Start the rain in a terminal when idle"); key: "screensaver"; fallback: false
                                    hint: qsTr("Opens a fullscreen terminal on every monitor. Any key or mouse movement closes it. Omarchy's own screensaver runs first unless you turn it off.") }
                                OptChoice { objectName: "screensaverAfter"; visible: backend.settings.screensaver === true; label: qsTr("Start after"); key: "screensaverAfter"; fallback: 300
                                    options: [ { text: qsTr("2 min"), value: 120 }, { text: qsTr("5 min"), value: 300 }, { text: qsTr("10 min"), value: 600 },
                                               { text: qsTr("15 min"), value: 900 }, { text: qsTr("30 min"), value: 1800 } ] }
                                Button { objectName: "tryScreensaver"; text: qsTr("Try it now"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.tryScreensaver() }
                                Button { objectName: "resetDefaults"; text: qsTr("Reset every setting"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: resetDialog.open() }
                            } } }
                }
            }
        }
    }

    Dialog {
        id: resetDialog
        objectName: "resetDialog"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        title: qsTr("Reset every setting?")
        standardButtons: Dialog.Cancel | Dialog.Ok
        Material.roundedScale: theme.radius
        onAccepted: backend.resetDefaults()
    }

    Popup {
        id: help
        objectName: "help"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 24
        background: Rectangle { color: theme.background; border.color: theme.colors.selection; radius: theme.radius }

        ColumnLayout {
            spacing: 8
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true
            Repeater {
                model: [
                    { keys: "1-8", action: qsTr("Jump to a section") },
                    { keys: "↑ ↓", action: qsTr("Previous or next section") },
                    { keys: "?", action: qsTr("Show or hide the shortcuts") },
                    { keys: "Q", action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 24
                    Label { Layout.preferredWidth: 64; text: modelData.keys; color: theme.accent; font.bold: true }
                    Label { text: modelData.action }
                }
            }
        }
    }
}
