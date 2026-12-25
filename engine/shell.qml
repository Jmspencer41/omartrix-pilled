import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "glyphsets.js" as GlyphSets

ShellRoot {
  id: root

  // ------------------------------------------------------------------
  // Config: ~/.config/omartrix/config.json, reloaded live on every save.
  // ------------------------------------------------------------------
  readonly property string home: Quickshell.env("HOME")
  property var cfg: ({})
  function opt(k, d) { return cfg[k] !== undefined ? cfg[k] : d }

  FileView {
    path: root.home + "/.config/omartrix/config.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: { try { root.cfg = JSON.parse(text()) } catch (e) { console.log("omartrix: config parse error") } }
  }

  readonly property string chars: GlyphSets.charsFor(cfg)
  readonly property string fontFamily: opt("font", "Noto Sans Mono CJK JP")

  function hex(h, d) {
    h = (h || d).replace("#", "")
    return Qt.vector4d(parseInt(h.substr(0,2),16)/255, parseInt(h.substr(2,2),16)/255, parseInt(h.substr(4,2),16)/255, 1)
  }
  function mix4(a, b, t) { return Qt.vector4d(a.x+(b.x-a.x)*t, a.y+(b.y-a.y)*t, a.z+(b.z-a.z)*t, 1) }

  // ------------------------------------------------------------------
  // Sensors: cpu, battery, fullscreen, locked (one helper emits JSON lines).
  // ------------------------------------------------------------------
  property real cpu: 0
  property real battery: 100
  property bool charging: true
  property bool fullscreen: false
  property var covered: []          // monitors that have a fullscreen window on them
  property bool locked: false

  Process {
    running: true
    command: ["bash", Quickshell.shellPath("sensors.sh")]
    stdout: SplitParser {
      onRead: line => {
        try {
          const j = JSON.parse(line)
          root.cpu = j.cpu / 100
          root.battery = j.battery
          root.charging = j.status !== "Discharging"
          root.fullscreen = j.fullscreen
          root.covered = j.covered || []
          root.locked = j.locked
        } catch (e) {}
      }
    }
  }

  // Notifications: any Notify call on the session bus triggers a burst.
  property real burst: 0
  Process {
    running: root.opt("reactNotify", true)
    command: ["dbus-monitor", "--session", "interface='org.freedesktop.Notifications',member='Notify'"]
    stdout: SplitParser { onRead: line => { if (line.indexOf("member=Notify") >= 0) root.burst = 1.0 } }
  }

  // ------------------------------------------------------------------
  // Derived state.
  // ------------------------------------------------------------------
  // Locked pauses every monitor; a fullscreen window pauses only the monitor it is on (see each window).
  readonly property bool paused: opt("pauseLocked", true) && locked
  function screenCovered(name) { return opt("pauseFullscreen", true) && covered.indexOf(name) >= 0 }
  readonly property real cpuMul: opt("reactCpu", true) ? 1 + cpu * opt("cpuGain", 1.5) : 1
  readonly property bool batteryLow: opt("reactBattery", true) && !charging && battery <= opt("batteryLow", 20)
  property real pulse: 0
  property real hourMix: 0

  Timer {  // low-battery pulse, time-of-day colour, burst decay
    interval: 50; running: true; repeat: true
    onTriggered: {
      root.pulse = root.batteryLow ? 0.55 + 0.45 * Math.sin(Date.now() / 450) : 0
      root.burst = Math.max(0, root.burst - 0.04)
      const h = new Date().getHours() + new Date().getMinutes() / 60
      const night = (h >= 21.5 || h < 5.5) ? 1 : (h >= 19 && h < 21.5) ? (h - 19) / 2.5 : (h >= 5.5 && h < 7) ? 1 - (h - 5.5) / 1.5 : 0
      root.hourMix = root.opt("nightShift", false) ? night : 0
    }
  }

  // Glitch: random bursts at a configurable rate, plus a short one with each notification.
  property real glitchNow: 0
  property real glitchSeed: 0
  Timer {
    interval: 80; running: true; repeat: true
    property int hold: 0
    onTriggered: {
      const amt = root.opt("glitch", 0)
      const every = Math.max(2, root.opt("glitchEvery", 12))
      if (hold > 0) { hold--; root.glitchSeed = Math.floor(Math.random() * 1000); root.glitchNow = amt }
      else {
        root.glitchNow = (root.burst > 0.7 && root.opt("reactNotify", true)) ? Math.max(amt, 0.5) * 0.6 : 0
        if (amt > 0 && Math.random() < 0.08 / every * 12) hold = 3 + Math.floor(Math.random() * 5)
      }
    }
  }

  // Clock / message reveal. Two modes:
  //  - periodic: every revealEvery seconds the rain forms the text, holds it, then fades.
  //  - always on (revealForever): the text stays up. With "both", it switches between the time
  //    and the message every revealEvery seconds, dipping out and back in on each switch.
  property real reveal: 0
  property string revealText: ""
  property int revealCount: 0
  property string foreverKind: ""
  property string pendingText: ""
  property double foreverStart: Date.now()
  readonly property string clockMode: opt("reveal", "off")   // off | clock | message | both
  readonly property bool revealForever: opt("revealForever", false) && clockMode !== "off"
  readonly property real foreverLevel: 1.0

  function clockText() { return Qt.formatTime(new Date(), "hh:mm") }
  function messageText() { return opt("message", "WAKE UP") }

  function tickForever() {
    let kind = clockMode
    if (kind === "both") {
      const slot = Math.floor((Date.now() - foreverStart) / 1000 / Math.max(5, opt("revealEvery", 60)))
      kind = slot % 2 === 0 ? "clock" : "message"
    }
    const text = kind === "clock" ? clockText() : messageText()
    if (kind !== foreverKind) {
      foreverKind = kind
      pendingText = text
      switchAnim.restart()
    } else if (text !== revealText && !switchAnim.running) {
      revealText = text   // the minute rolled over, or the message was edited
    }
  }

  onRevealForeverChanged: {
    revealAnim.stop(); switchAnim.stop()
    foreverKind = ""
    foreverStart = Date.now()
    // Leaving always-on mode fades the text out; entering it is handled by the next tick.
    if (!revealForever) fadeOut.restart()
  }

  Timer {
    interval: 1000; running: root.clockMode !== "off"; repeat: true
    property int t: 0
    onTriggered: {
      if (root.revealForever) { root.tickForever(); return }
      t++
      if (t >= root.opt("revealEvery", 60)) {
        t = 0
        const m = root.clockMode
        const useClock = m === "clock" || (m === "both" && root.revealCount % 2 === 0)
        root.revealText = useClock ? root.clockText() : root.messageText()
        root.revealCount++
        revealAnim.restart()
      }
    }
  }
  SequentialAnimation {
    id: revealAnim
    NumberAnimation { target: root; property: "reveal"; to: 1; duration: 2200; easing.type: Easing.InOutQuad }
    PauseAnimation { duration: root.opt("revealHold", 4) * 1000 }
    NumberAnimation { target: root; property: "reveal"; to: 0; duration: 2200; easing.type: Easing.InOutQuad }
  }
  // Always on: fade out whatever is showing, swap the text, fade back to the steady level.
  SequentialAnimation {
    id: switchAnim
    NumberAnimation { target: root; property: "reveal"; to: 0; duration: root.reveal > 0.05 ? 900 : 1; easing.type: Easing.InOutQuad }
    ScriptAction { script: root.revealText = root.pendingText }
    NumberAnimation { target: root; property: "reveal"; to: root.foreverLevel; duration: 1600; easing.type: Easing.InOutQuad }
  }
  NumberAnimation { id: fadeOut; target: root; property: "reveal"; to: 0; duration: 1600; easing.type: Easing.InOutQuad }

  // ------------------------------------------------------------------
  // Terminal screensaver: after `screensaverAfter` seconds idle, open the rain in a fullscreen
  // terminal. Any activity ends it. Idle inhibitors (video, calls) are respected.
  // ------------------------------------------------------------------
  IdleMonitor {
    enabled: root.opt("screensaver", false) && !root.locked
    timeout: Math.max(30, root.opt("screensaverAfter", 300))
    respectInhibitors: true
    onIsIdleChanged: {
      if (isIdle) {
        root.saverSince = Date.now()
        saverStart.running = true
      } else if (Date.now() - root.saverSince > 6000) {
        // Opening a window per monitor moves the pointer, which looks like activity. Ignore that
        // for a few seconds; the terminal itself still closes on any key or click.
        saverStop.running = true
      }
    }
  }
  property double saverSince: 0
  Process { id: saverStart; command: [root.home + "/.local/bin/omartrix", "screensaver", "start"] }
  Process { id: saverStop;  command: [root.home + "/.local/bin/omartrix", "screensaver", "stop"] }

  // Scheduled new looks (randomEvery): the command decides whether one is due, so this only asks.
  Process { id: randomProc; command: [root.home + "/.local/bin/omartrix", "random", "--scheduled"] }
  Timer { interval: 90000; running: true; onTriggered: if (root.opt("randomEvery", "off") !== "off") randomProc.running = true }
  Timer { interval: 1800000; running: true; repeat: true; onTriggered: if (root.opt("randomEvery", "off") !== "off") randomProc.running = true }

  // ------------------------------------------------------------------
  // The wallpaper.
  // ------------------------------------------------------------------
  Variants {
  model: Quickshell.screens
  PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property bool halted: root.paused || root.screenCovered(modelData.name)
    anchors { top: true; bottom: true; left: true; right: true }
    color: "black"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "omartrix-rain"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property int cw: 40
    readonly property int ch: 54
    readonly property var glyphList: Array.from(new Set(Array.from(root.chars)))
    readonly property int acols: Math.min(16, Math.max(1, glyphList.length))
    readonly property int arows: Math.max(1, Math.ceil(glyphList.length / acols))
    readonly property real dpr: win.screen ? win.screen.devicePixelRatio : 1

    Item {
      id: atlasItem
      width: win.acols * win.cw; height: win.arows * win.ch
      visible: false
      Repeater {
        model: win.glyphList
        Text {
          required property string modelData
          required property int index
          x: (index % win.acols) * win.cw; y: Math.floor(index / win.acols) * win.ch
          width: win.cw; height: win.ch
          horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
          text: modelData; color: "white"
          font.family: root.fontFamily; font.pixelSize: 40
        }
      }
    }
    ShaderEffectSource {
      id: atlasTex
      sourceItem: atlasItem; hideSource: true; live: false; smooth: true
      Component.onCompleted: scheduleUpdate()
    }
    Connections { target: win; function onGlyphListChanged() { Qt.callLater(atlasTex.scheduleUpdate) } }

    // Mask for the clock / message: big text, sampled by the shader per cell.
    Item {
      id: maskItem
      width: 1920; height: Math.round(1920 * (win.height > 0 && win.width > 0 ? win.height / win.width : 0.5625)); visible: false
      Text {
        anchors.centerIn: parent
        text: root.revealText
        color: "white"
        font.family: root.fontFamily
        font.bold: true
        font.pixelSize: Math.min(420, Math.floor(2600 / Math.max(1, root.revealText.length)))
      }
    }
    ShaderEffectSource {
      id: maskTex
      sourceItem: maskItem; hideSource: true; live: true; smooth: true
    }

    // Time: vsync-driven, or capped when "fps" is set.
    property real t: 0
    FrameAnimation {
      running: !win.halted && root.opt("fps", 0) <= 0
      onTriggered: win.t += frameTime * root.opt("timeScale", 1.0) * root.cpuMul * (1 + root.burst * 1.5)
    }
    Timer {
      running: !win.halted && root.opt("fps", 0) > 0
      interval: 1000 / Math.max(1, root.opt("fps", 30)); repeat: true
      onTriggered: win.t += (interval / 1000) * root.opt("timeScale", 1.0) * root.cpuMul * (1 + root.burst * 1.5)
    }

    ShaderEffect {
      anchors.fill: parent
      visible: !win.halted
      property vector2d res: Qt.vector2d(width * win.dpr, height * win.dpr)
      property real time: win.t
      property real cellW: root.opt("size", 1.0) * 20 * win.dpr
      property real cellH: root.opt("size", 1.0) * 27 * win.dpr
      property real atlasCols: win.acols
      property real atlasRows: win.arows
      property real glyphCount: win.glyphList.length
      property real density: Math.min(1, root.opt("density", 0.85) + (root.opt("reactCpu", true) ? root.cpu * 0.15 : 0))
      property real tail: root.opt("tail", 1.0)
      property real speed: root.opt("speed", 1.0)
      property real flicker: root.opt("flicker", 2.0)
      property real head: root.opt("head", 1.0)
      property real glow: root.opt("glow", 0.6)
      property real scan: root.opt("scanlines", 0.0)
      property real accentPct: root.opt("accentPct", 0.1)
      property real layers: root.opt("depth", true) ? 3 : 1
      property real reveal: root.reveal
      property real burst: root.burst
      property real glitch: root.glitchNow
      property real glitchSeed: root.glitchSeed
      property real alert: root.pulse
      property real textStrength: root.opt("revealStrength", 0.5)
      property real crtCurve: root.opt("crtCurve", false) ? 1 : 0
      property real crtFringe: root.opt("crtFringe", 0)
      property real crtVignette: root.opt("crtVignette", 0)
      property real direction: Math.max(0, ["down", "up", "left", "right"].indexOf(root.opt("direction", "down")))
      property vector4d baseColor: root.mix4(root.hex(root.opt("color", ""), "00ff41"),
                                              root.hex(root.opt("nightColor", ""), "ffb000"), root.hourMix)
      property vector4d accentA: root.hex(root.opt("accentA", ""), "ff1744")
      property vector4d accentB: root.hex(root.opt("accentB", ""), "1e90ff")
      property vector4d alertColor: root.hex(root.opt("alertColor", ""), "ff1744")
      property variant atlas: atlasTex
      property variant maskTex: maskTex
      fragmentShader: Qt.resolvedUrl("rain.frag.qsb")
    }
  }
  }
}
