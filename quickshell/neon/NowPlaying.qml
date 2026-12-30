import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

/**
 * NowPlaying — auto-detects the active MPRIS player and exposes metadata,
 * playback state, transport controls and a live cava spectrum.
 */
Item {
    id: np
    visible: false

    readonly property int barCount: 10
    readonly property string cavaConf: Qt.resolvedUrl("cava-neon.conf").toString().replace("file://", "")

    property var player: null
    property var players: Mpris.players ? (Mpris.players.values || []) : []

    property bool hasPlayer: player !== null
    property bool isPlaying: player ? player.isPlaying === true : false
    property string title: (player && player.trackTitle) ? player.trackTitle : ""
    property string artist: (player && player.trackArtist) ? player.trackArtist : ""
    property string album: (player && player.trackAlbum) ? player.trackAlbum : ""
    property string artUrl: (player && player.trackArtUrl) ? player.trackArtUrl : ""
    property string identity: (player && player.identity) ? player.identity : ""
    // Quickshell's MprisPlayer already exposes position / length in seconds.
    property real length: player ? (player.length || 0) : 0
    property real position: 0
    property real volume: player ? (player.volume || 0) : 0
    property bool canControl: player ? player.canControl === true : false
    property bool canSeek: player ? player.canSeek === true : false

    // Real spectrum from cava (0..1 per bar)
    property var bars: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

    readonly property string stateLabel: !hasPlayer ? "NO SIGNAL"
        : isPlaying ? "PLAYING"
        : (title.length > 0 ? "PAUSED" : "IDLE")

    function pickPlayer() {
        const list = np.players;
        if (!list || list.length === 0) {
            if (np.player !== null) np.player = null;
            return;
        }
        let chosen = null;
        // Keep the current player while it is still playing
        if (np.player && np.player.isPlaying && list.indexOf(np.player) !== -1)
            chosen = np.player;
        if (!chosen) {
            for (const p of list) {
                if (p.isPlaying) { chosen = p; break; }
            }
        }
        if (!chosen && np.player && list.indexOf(np.player) !== -1)
            chosen = np.player;
        if (!chosen) {
            for (const p of list) {
                if (p.trackTitle && p.trackTitle.length > 0) { chosen = p; break; }
            }
        }
        if (!chosen) chosen = list[0];

        if (chosen !== np.player) {
            np.player = chosen;
            np.position = chosen ? (chosen.position || 0) : 0;
        }
    }

    function toggle()     { if (player && player.canTogglePlaying) player.togglePlaying(); }
    function next()       { if (player && player.canGoNext) player.next(); }
    function previous()   { if (player && player.canGoPrevious) player.previous(); }
    function seekFraction(frac) {
        if (!player || !player.canSeek || length <= 0) return;
        const f = Math.max(0, Math.min(1, frac));
        player.position = f * length;
        position = f * length;
    }
    function setVolume(v) {
        if (player && player.volumeSupported) {
            player.volume = Math.max(0, Math.min(1, v));
        }
    }

    function fmtTime(sec) {
        const s = Math.max(0, Math.floor(sec || 0));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + (r < 10 ? "0" : "") + r;
    }

    // ---- cava: real audio-reactive spectrum ----
    Process {
        id: cavaProc
        command: ["cava", "-p", np.cavaConf]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (line) => {
                if (!line) return;
                const arr = line.split(";");
                if (arr.length < np.barCount) return;
                const next = [];
                for (let i = 0; i < np.barCount; i++) {
                    const raw = parseInt(arr[Math.floor(i * arr.length / np.barCount)]) || 0;
                    next.push(Math.max(0, Math.min(1, raw / 100)));
                }
                np.bars = next;
            }
        }
        onExited: cavaRestart.restart()
    }
    Timer {
        id: cavaRestart
        interval: 2500
        onTriggered: if (!cavaProc.running) cavaProc.running = true
    }

    // ---- polling loop: player tracking + position interpolation ----
    Timer {
        interval: 400
        repeat: true
        running: true
        onTriggered: {
            np.pickPlayer();
            if (np.player && np.isPlaying && np.length > 0) {
                const actual = np.player.position || 0;
                if (Math.abs(actual - np.position) > 2) np.position = actual;
                else np.position = Math.min(np.length, np.position + 0.4);
            } else if (np.player) {
                np.position = np.player.position || 0;
            } else {
                np.position = 0;
            }
        }
    }

    Component.onCompleted: pickPlayer()
}
