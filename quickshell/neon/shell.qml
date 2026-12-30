import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications

ShellRoot {
    id: shell

    readonly property string neonDir: Qt.resolvedUrl(".").toString().replace("file://", "") + "/"

    // ---------------- UI state (only one flyout open at a time) ----------------
    property bool mediaExpanded: false
    property bool ccExpanded: false
    property bool sessionExpanded: false
    property bool sysExpanded: false

    // ---------------- telemetry (fed by stats.sh) ----------------
    property real cpu: 0
    property real mem: 0
    property int vol: 0
    property bool muted: false
    property bool micMuted: false
    property bool netUp: false
    property string netType: "none"
    property string netName: ""

    // ---------------- fcitx5 input method ----------------
    property int imeState: 0            // 0 = fcitx5 absent, 1 = inactive, 2 = active
    property string imeName: ""         // current IM id, e.g. "pinyin" / "rime"
    readonly property bool imeOn: imeState === 2 && imeName.indexOf("keyboard") !== 0
    function imeToggle() {
        if (imeState === 0) return;
        // Flip optimistically for instant feedback; ime-watch.sh corrects within 0.6 s.
        imeState = (imeState === 2) ? 1 : 2;
        Quickshell.execDetached(["bash", neonDir + "neon-ime.sh", "toggle"]);
    }
    function imeConfig() {
        Quickshell.execDetached(["bash", neonDir + "neon-ime.sh", "config"]);
    }
    Process {
        id: imeProc
        command: ["bash", shell.neonDir + "ime-watch.sh"]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                const parts = String(line).split("\t");
                const st = parseInt(parts[0]) || 0;
                const name = parts.length > 1 ? parts.slice(1).join("\t").trim() : "";
                if (shell.imeState !== st) shell.imeState = st;
                if (shell.imeName !== name) shell.imeName = name;
            }
        }
        onExited: imeRestart.start()
    }
    Timer {
        id: imeRestart
        interval: 1000
        onTriggered: if (!imeProc.running) imeProc.running = true
    }

    // ---------------- OSD (volume / microphone) ----------------
    property bool osdVisible: false
    property string osdKind: "vol"      // vol | mic
    property real osdValue: 0           // 0..1
    property bool osdMuted: false
    property int osdSeq: 0              // bumped on every update so the bar can re-animate
    property var _osdPending: null

    // ---------------- weather & updates ----------------
    property int weatherCode: 0
    property string weatherTemp: ""
    property string weatherFeels: ""
    property string weatherDesc: ""
    property string weatherCity: ""
    property bool weatherOk: false
    property bool weatherLoading: false
    property int updateCount: 0
    property bool updatesLoading: false

    // ---------------- notifications ----------------
    property var popups: []             // live toast cards
    property var history: []            // recent notifications shown in Control Center
    readonly property int notifCount: history.length

    // ---------------- panel helpers ----------------
    function closePanels(keep) {
        if (keep !== "media") mediaExpanded = false;
        if (keep !== "cc") ccExpanded = false;
        if (keep !== "session") sessionExpanded = false;
        if (keep !== "sys") sysExpanded = false;
    }
    function toggleMedia() {
        const v = !mediaExpanded;
        closePanels();
        mediaExpanded = v;
    }
    function toggleCc() {
        const v = !ccExpanded;
        closePanels();
        ccExpanded = v;
    }
    function toggleSession() {
        const v = !sessionExpanded;
        closePanels();
        sessionExpanded = v;
    }
    function toggleSys() {
        const v = !sysExpanded;
        closePanels();
        sysExpanded = v;
    }
    function openLauncher() {
        closePanels();
        Quickshell.execDetached(["fuzzel", "--config", neonDir + "fuzzel-neon.ini"]);
    }
    function runScript(name, args) {
        closePanels();
        Quickshell.execDetached(["bash", neonDir + name].concat(args || []));
    }

    // ---------------- telemetry ----------------
    function applyStats(text) {
        const out = {};
        const lines = String(text).split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line) continue;
            const p = line.indexOf("=");
            if (p > 0) out[line.slice(0, p).trim()] = line.slice(p + 1).trim();
        }
        if ("cpu" in out) shell.cpu = parseInt(out.cpu) || 0;
        if ("mem" in out) shell.mem = parseInt(out.mem) || 0;
        if ("vol" in out) shell.vol = parseInt(out.vol) || 0;
        if ("muted" in out) shell.muted = out.muted === "1";
        if ("mic_muted" in out) shell.micMuted = out.mic_muted === "1";
        if ("net" in out) shell.netUp = out.net === "1";
        if ("nettype" in out) shell.netType = out.nettype || "none";
        if ("netname" in out) shell.netName = out.netname || "";
    }

    Process {
        id: statsProc
        command: ["bash", shell.neonDir + "stats.sh"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: shell.applyStats(text)
        }
    }
    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: if (!statsProc.running) statsProc.running = true
    }

    // ---------------- OSD actions ----------------
    function showOsd(kind, value, muted) {
        osdKind = kind;
        osdValue = value;
        osdMuted = muted;
        osdVisible = true;
        osdSeq++;
        osdTimer.restart();
    }
    function runOsd(args) {
        if (osdProc.running) { _osdPending = args; return; }
        osdProc.command = ["bash", shell.neonDir + "neon-osd.sh"].concat(args);
        osdProc.running = true;
    }
    Timer {
        id: osdTimer
        interval: 1700
        onTriggered: shell.osdVisible = false
    }
    function applyOsd(text) {
        const parts = String(text).trim().split(/\s+/);
        if (parts[0] === "vol") {
            const v = parseInt(parts[1]) || 0;
            vol = v;
            muted = parts[2] === "1";
            showOsd("vol", v / 100, muted);
        } else if (parts[0] === "mic") {
            micMuted = parts[1] === "1";
            showOsd("mic", 1, micMuted);
        }
    }
    Process {
        id: osdProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: shell.applyOsd(text)
        }
        onExited: {
            if (shell._osdPending) {
                const next = shell._osdPending;
                shell._osdPending = null;
                shell.runOsd(next);
            }
        }
    }

    // ---------------- notifications ----------------
    NotificationServer {
        id: notifs
        keepOnReload: true
        onNotification: (n) => {
            // Track the notification so the server does not destroy it on expiry;
            // our history can then safely call dismiss() at any time.
            n.tracked = true;
            shell.popups = shell.popups.concat([n]).slice(-4);
            shell.history = [n].concat(shell.history);
            if (shell.history.length > 12) {
                const evicted = shell.history.slice(12);
                shell.history = shell.history.slice(0, 12);
                for (let i = 0; i < evicted.length; i++) {
                    try { evicted[i].dismiss(); } catch (e) {}
                }
            }
        }
    }
    function removePopup(n) {
        popups = popups.filter(p => p !== n);
    }
    function dismissNotif(n) {
        removePopup(n);
        history = history.filter(p => p !== n);
        try { n.dismiss(); } catch (e) {}
    }
    function dismissAllNotifs() {
        for (let i = 0; i < history.length; i++) {
            try { history[i].dismiss(); } catch (e) {}
        }
        popups = [];
        history = [];
    }

    // ---------------- weather & updates backend ----------------
    function applyWeather(text) {
        const out = {};
        const lines = String(text).split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line) continue;
            const p = line.indexOf("=");
            if (p > 0) out[line.slice(0, p).trim()] = line.slice(p + 1).trim();
        }
        if ("code" in out) shell.weatherCode = parseInt(out.code) || 0;
        if ("temp" in out) shell.weatherTemp = out.temp || "";
        if ("feels" in out) shell.weatherFeels = out.feels || "";
        if ("desc" in out) shell.weatherDesc = out.desc || "";
        if ("city" in out) shell.weatherCity = out.city || "";
        shell.weatherOk = shell.weatherTemp !== "" && shell.weatherTemp !== "--";
    }
    function fetchWeather(force) {
        if (weatherProc.running) return;
        weatherProc.command = force
            ? ["bash", shell.neonDir + "neon-weather.sh", "--force"]
            : ["bash", shell.neonDir + "neon-weather.sh"];
        shell.weatherLoading = true;
        weatherProc.running = true;
    }
    Process {
        id: weatherProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                shell.applyWeather(text);
                shell.weatherLoading = false;
            }
        }
    }
    Timer {
        interval: 1800000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: shell.fetchWeather(false)
    }

    function applyUpdates(text) {
        const m = String(text).match(/count=(\d+)/);
        if (m) shell.updateCount = parseInt(m[1]) || 0;
    }
    function fetchUpdates(force) {
        if (updatesProc.running) return;
        updatesProc.command = force
            ? ["bash", shell.neonDir + "neon-updates.sh", "--refresh"]
            : ["bash", shell.neonDir + "neon-updates.sh"];
        shell.updatesLoading = true;
        updatesProc.running = true;
    }
    Process {
        id: updatesProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                shell.applyUpdates(text);
                shell.updatesLoading = false;
            }
        }
    }
    Timer {
        interval: 1800000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: shell.fetchUpdates(false)
    }

    // ---------------- idle: auto lock + screen off ----------------
    function envInt(name, fallback) {
        try {
            const v = Quickshell.env(name);
            const n = parseInt(v);
            if (!isNaN(n) && n > 0) return n;
        } catch (e) {}
        return fallback;
    }
    property int idleLockSec: envInt("NEON_IDLE_LOCK_SEC", 300)
    property int idleScreenSec: envInt("NEON_IDLE_SCREEN_SEC", 900)
    property bool screenOff: false

    function mediaPlaying() { return np && np.isPlaying === true; }

    function tryAutoLock() {
        if (!lockIdle.isIdle) { lockRetry.stop(); return; }
        if (mediaPlaying()) { lockRetry.restart(); return; }
        lockRetry.stop();
        Quickshell.execDetached(["bash", shell.neonDir + "neon-lock.sh"]);
    }
    function tryScreenOff() {
        if (!screenIdle.isIdle) { screenRetry.stop(); return; }
        if (mediaPlaying()) { screenRetry.restart(); return; }
        screenRetry.stop();
        if (!screenOff) {
            screenOff = true;
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "disable" })']);
        }
    }
    function wakeScreen() {
        screenRetry.stop();
        if (screenOff) {
            screenOff = false;
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "enable" })']);
        }
    }
    IdleMonitor {
        id: lockIdle
        timeout: shell.idleLockSec
        respectInhibitors: false
        enabled: true
        onIsIdleChanged: {
            if (isIdle) shell.tryAutoLock();
            else lockRetry.stop();
        }
    }
    Timer {
        id: lockRetry
        interval: 15000
        repeat: false
        onTriggered: shell.tryAutoLock()
    }
    IdleMonitor {
        id: screenIdle
        timeout: shell.idleScreenSec
        respectInhibitors: false
        enabled: true
        onIsIdleChanged: {
            if (isIdle) shell.tryScreenOff();
            else shell.wakeScreen();
        }
    }
    Timer {
        id: screenRetry
        interval: 15000
        repeat: false
        onTriggered: shell.tryScreenOff()
    }

    // ---------------- components ----------------
    NowPlaying { id: np }
    NeonBar { shell: shell; np: np }
    MediaPanel { shell: shell; np: np }
    ControlCenter { shell: shell; np: np }
    SystemPanel { shell: shell }
    SessionMenu { shell: shell }
    Osd { shell: shell }
    NotificationPopups { shell: shell }
    WsHud { id: wsHud; shell: shell }
    Flash { id: shotFlash }

    // ---------------- global shortcuts (hl.dsp.global("neon:*")) ----------------
    GlobalShortcut {
        appid: "neon"; name: "media"
        description: "NEON: toggle Now Playing panel"
        onPressed: shell.toggleMedia()
    }
    GlobalShortcut {
        appid: "neon"; name: "panel"
        description: "NEON: toggle Control Center"
        onPressed: shell.toggleCc()
    }
    GlobalShortcut {
        appid: "neon"; name: "session"
        description: "NEON: toggle session / power menu"
        onPressed: shell.toggleSession()
    }
    GlobalShortcut {
        appid: "neon"; name: "system"
        description: "NEON: toggle network / bluetooth / power panel"
        onPressed: shell.toggleSys()
    }
    GlobalShortcut {
        appid: "neon"; name: "launcher"
        description: "NEON: open application launcher"
        onPressed: shell.openLauncher()
    }
    GlobalShortcut {
        appid: "neon"; name: "hud"
        description: "NEON: preview workspace HUD"
        onPressed: wsHud.flash((Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0)
            ? Hyprland.focusedWorkspace.id : wsHud.shownWs)
    }
    GlobalShortcut {
        appid: "neon"; name: "clearNotifs"
        description: "NEON: dismiss all notifications"
        onPressed: shell.dismissAllNotifs()
    }
    GlobalShortcut {
        appid: "neon"; name: "flash"
        description: "NEON: screenshot flash feedback"
        onPressed: shotFlash.fire()
    }
    GlobalShortcut {
        appid: "neon"; name: "mediaToggle"
        description: "NEON: play / pause"
        onPressed: if (np.player) np.toggle()
    }
    GlobalShortcut {
        appid: "neon"; name: "mediaNext"
        description: "NEON: next track"
        onPressed: np.next()
    }
    GlobalShortcut {
        appid: "neon"; name: "mediaPrev"
        description: "NEON: previous track"
        onPressed: np.previous()
    }
    GlobalShortcut {
        appid: "neon"; name: "mediaStop"
        description: "NEON: stop playback"
        onPressed: if (np.player && np.isPlaying) np.toggle()
    }
    GlobalShortcut {
        appid: "neon"; name: "volUp"
        description: "NEON: volume up"
        onPressed: shell.runOsd(["vol", "up"])
    }
    GlobalShortcut {
        appid: "neon"; name: "volDown"
        description: "NEON: volume down"
        onPressed: shell.runOsd(["vol", "down"])
    }
    GlobalShortcut {
        appid: "neon"; name: "volMute"
        description: "NEON: mute output"
        onPressed: shell.runOsd(["vol", "mute"])
    }
    GlobalShortcut {
        appid: "neon"; name: "micMute"
        description: "NEON: mute microphone"
        onPressed: shell.runOsd(["mic", "toggle"])
    }
}
