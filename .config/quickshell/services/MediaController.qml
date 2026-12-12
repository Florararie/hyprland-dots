import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Single source of truth for MPRIS: keeps the selected player, ticks the
// playback position locally (MPRIS position updates are sparse) and lets the
// bar widget and media panel agree on what "now playing" means.
Item {
    id: root

    property var players: []
    property var player: null

    property real position: 0
    property bool seeking: false
    property real seekPreview: 0

    readonly property real length: player && player.length > 0 ? player.length : 0
    readonly property bool canSeek: player !== null && player.positionSupported
                                     && player.canSeek && length > 0
    readonly property bool hasPlayer: player !== null
    readonly property bool multiple: players.length > 1
    // Any player, not just the selected one: a background browser tab counts
    // as playback when deciding whether to hold the idle inhibitor.
    readonly property bool anyPlaying: {
        for (var i = 0; i < root.players.length; i++) {
            if (root.players[i].isPlaying)
                return true;
        }
        return false;
    }
    readonly property bool canShuffle: player !== null && player.shuffleSupported
    readonly property bool shuffleOn: player !== null && player.shuffle
    readonly property bool canLoop: player !== null && player.loopSupported
    readonly property int loopState: player !== null ? player.loopState : 0

    readonly property string title: player && player.trackTitle ? player.trackTitle : ""
    readonly property string artist: player && player.trackArtist ? player.trackArtist : ""
    readonly property string album: player && player.trackAlbum ? player.trackAlbum : ""
    readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""
    readonly property string identity: player && player.identity ? player.identity : ""

    signal sourceChanged

    property double lastTick: 0

    function indexOf(list, item) {
        for (var i = 0; i < list.length; i++) {
            if (list[i] === item)
                return i;
        }
        return -1;
    }

    function select(candidate) {
        if (candidate === root.player)
            return;
        root.player = candidate;
        root.position = candidate ? Math.max(0, candidate.position) : 0;
        root.lastTick = Date.now();
        root.sourceChanged();
    }

    function playingPlayer() {
        for (var i = 0; i < root.players.length; i++) {
            if (root.players[i].isPlaying)
                return root.players[i];
        }
        return null;
    }

    // Prefer keeping the user's choice, otherwise follow whichever source is
    // actually playing and fall back to the first available player.
    function refresh(force) {
        var list = Mpris.players.values;
        root.players = list;

        var current = root.player;
        if (!force && current !== null && indexOf(list, current) >= 0) {
            if (!current.isPlaying) {
                var playing = playingPlayer();
                if (playing !== null && playing !== current)
                    select(playing);
            }
            return;
        }

        if (current !== null && indexOf(list, current) < 0)
            root.player = null;

        var next = playingPlayer();
        if (next === null && list.length > 0)
            next = list[0];
        select(next);
    }

    function toggle() {
        if (player && player.canTogglePlaying)
            player.togglePlaying();
    }

    function next() {
        if (player && player.canGoNext)
            player.next();
    }

    function previous() {
        if (player && player.canGoPrevious)
            player.previous();
    }

    function toggleShuffle() {
        if (player && player.shuffleSupported)
            player.shuffle = !player.shuffle;
    }

    function cycleLoop() {
        if (!player || !player.loopSupported)
            return;
        if (player.loopState === MprisLoopState.None)
            player.loopState = MprisLoopState.Playlist;
        else if (player.loopState === MprisLoopState.Playlist)
            player.loopState = MprisLoopState.Track;
        else
            player.loopState = MprisLoopState.None;
    }

    function beginSeek(value) {
        root.seeking = true;
        root.seekPreview = value;
    }

    function updateSeek(value) {
        root.seekPreview = value;
    }

    function commitSeek(value) {
        root.seeking = false;
        if (!player || !canSeek)
            return;
        var target = Math.max(0, Math.min(length, value));
        player.position = target;
        root.position = target;
        root.lastTick = Date.now();
    }

    function cycle(delta) {
        if (root.players.length < 2)
            return;
        var index = indexOf(root.players, root.player);
        if (index < 0)
            index = 0;
        var nextIndex = (index + delta + root.players.length) % root.players.length;
        select(root.players[nextIndex]);
    }

    function format(seconds) {
        if (!seconds || seconds < 0 || !isFinite(seconds))
            return "0:00";
        var total = Math.floor(seconds);
        var hours = Math.floor(total / 3600);
        var minutes = Math.floor((total % 3600) / 60);
        var secs = total % 60;
        var pad = secs < 10 ? "0" : "";
        if (hours > 0)
            return hours + ":" + (minutes < 10 ? "0" : "") + minutes + ":" + pad + secs;
        return minutes + ":" + pad + secs;
    }

    Component.onCompleted: refresh(true)

    Connections {
        target: Mpris.players
        function onValuesChanged() { root.refresh(false); }
    }

    // Track changes, seeks and play/pause on the selected source.
    Connections {
        target: root.player
        function onPositionChanged() {
            if (root.seeking || !root.player)
                return;
            var actual = Math.max(0, root.player.position);
            if (Math.abs(actual - root.position) > 1.5) {
                root.position = actual;
                root.lastTick = Date.now();
            }
        }
        function onIsPlayingChanged() {
            root.lastTick = Date.now();
            if (root.player && !root.player.isPlaying)
                root.refresh(false);
        }
        function onLengthChanged() {
            if (root.player && root.length > 0 && root.position > root.length)
                root.position = root.length;
        }
    }

    Timer {
        interval: 200
        repeat: true
        running: root.player !== null && root.player.isPlaying && !root.seeking
        onTriggered: {
            var now = Date.now();
            var elapsed = (now - root.lastTick) / 1000;
            root.lastTick = now;
            // Guard against suspend/resume jumps.
            if (elapsed < 0 || elapsed > 5)
                return;
            root.position += elapsed;
            if (root.length > 0 && root.position > root.length)
                root.position = root.length;
        }
    }
}
