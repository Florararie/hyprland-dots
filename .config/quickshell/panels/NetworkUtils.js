// Pure helpers for the network panel: nmcli parsing, strength bands and
// access-point snapshots. No QML objects are stored here; NetworkManager
// deletes its access points, so only plain values leave this file.

function signalStrength(network) {
    if (!network)
        return 0;
    var value = network.signalStrength;
    if (value <= 1)
        value = value * 100;
    return Math.max(0, Math.min(100, Math.round(value)));
}

function signalLevel(value) {
    if (value <= 1)
        value = value * 100;
    if (value >= 80)
        return 4;
    if (value >= 60)
        return 3;
    if (value >= 40)
        return 2;
    if (value >= 20)
        return 1;
    return 0;
}

function strengthText(network) {
    if (!network)
        return "0%";
    return (network.strength !== undefined ? network.strength
                                           : signalStrength(network)) + "%";
}

function sortNetworks(a, b) {
    if (a.known !== b.known)
        return a.known ? -1 : 1;
    var bandA = signalLevel(a.strength || 0);
    var bandB = signalLevel(b.strength || 0);
    if (bandA !== bandB)
        return bandB - bandA;
    return String(a.name).localeCompare(String(b.name));
}

// One row per SSID, keeping the strongest access point. Mesh and dual-band
// setups advertise the same name more than once.
function pickNetworks(list) {
    var best = {};
    for (var i = 0; i < list.length; i++) {
        var network = list[i];
        if (!network || network.name === "" || network.connected)
            continue;
        var candidate = {
            "name": network.name,
            "strength": signalStrength(network),
            "security": network.security,
            "known": network.known
        };
        var existing = best[candidate.name];
        if (!existing || candidate.strength > existing.strength
                || (candidate.known && !existing.known))
            best[candidate.name] = candidate;
    }

    var ordered = [];
    for (var key in best)
        ordered.push(best[key]);
    return ordered.sort(sortNetworks).slice(0, 8);
}

function mergeNetworks(existing, fresh) {
    var merged = [];
    var byName = {};

    function add(network) {
        if (!network || typeof network.name !== "string" || network.name === "")
            return;
        var seen = byName[network.name];
        if (!seen) {
            byName[network.name] = network;
            merged.push(network);
        } else if (network.strength > seen.strength
                   || (network.known && !seen.known)) {
            merged[merged.indexOf(seen)] = network;
            byName[network.name] = network;
        }
    }

    existing.forEach(add);
    fresh.forEach(add);
    return merged;
}

// `nmcli -t` escapes the field separator and backslash, so a profile named
// "Home:5G" arrives as "Home\:5G". Split on unescaped colons only.
function splitFields(line) {
    var fields = [];
    var current = "";
    var escaped = false;
    for (var i = 0; i < line.length; i++) {
        var ch = line.charAt(i);
        if (escaped) {
            current += ch;
            escaped = false;
        } else if (ch === "\\") {
            escaped = true;
        } else if (ch === ":") {
            fields.push(current);
            current = "";
        } else {
            current += ch;
        }
    }
    fields.push(current);
    return fields;
}

// One saved NetworkManager profile, from a fixed
// NAME:TYPE:ACTIVE:AUTOCONNECT-PRIORITY `connection show` field order.
function parseProfiles(text) {
    var profiles = [];
    var lines = String(text).trim().split("\n");
    for (var i = 0; i < lines.length; i++) {
        if (lines[i] === "")
            continue;
        var fields = splitFields(lines[i]);
        if (fields.length < 4)
            continue;
        var priority = parseInt(fields[3]);
        profiles.push({
            "name": fields[0],
            "type": fields[1],
            "active": fields[2] === "yes",
            "priority": isFinite(priority) ? priority : 0
        });
    }
    return profiles;
}

function isVpnProfile(profile) {
    return profile && (profile.type === "vpn" || profile.type === "wireguard");
}

function isWifiProfile(profile) {
    return profile && profile.type === "802-11-wireless";
}

// Active profiles first, then the highest autoconnect priority, then name.
// Ties are broken by name so the order is stable before any priority edit.
function sortProfiles(a, b) {
    if (a.active !== b.active)
        return a.active ? -1 : 1;
    if (a.priority !== b.priority)
        return b.priority - a.priority;
    return String(a.name).localeCompare(String(b.name));
}

// Saved-network order is pure priority order; the active profile keeps its
// place and is marked instead of being pulled to the top, otherwise an arrow
// move would look like it did nothing.
function sortSavedProfiles(a, b) {
    if (a.priority !== b.priority)
        return b.priority - a.priority;
    return String(a.name).localeCompare(String(b.name));
}

// Moving one row only rewrites that profile: place it just above the row it
// passes, or just below the row it falls behind. This leaves every other
// saved network's priority untouched.
function moveProfile(list, name, delta) {
    var sorted = list.slice().sort(sortSavedProfiles);
    var index = -1;
    for (var i = 0; i < sorted.length; i++) {
        if (sorted[i].name === name) {
            index = i;
            break;
        }
    }
    var target = index + delta;
    if (index < 0 || target < 0 || target >= sorted.length)
        return null;
    var neighbour = sorted[target];
    var priority = delta < 0 ? neighbour.priority + 1 : neighbour.priority - 1;
    return {
        "name": name,
        "priority": Math.max(-999, Math.min(999, priority))
    };
}

// Translate NetworkManager's stderr into something a panel row can show.
// The phrase list is deliberately short: unmatched text falls back to the
// first useful line instead of pretending to know the cause.
function explainNmcli(text) {
    var raw = String(text || "").trim();
    var lower = raw.toLowerCase();
    if (raw === "")
        return "The network action returned no explanation";
    if (lower.indexOf("not authorized") >= 0
            || lower.indexOf("insufficient privileges") >= 0)
        return "NetworkManager did not authorize this change";
    if (lower.indexOf("secrets were required") >= 0
            || lower.indexOf("no secrets") >= 0)
        return "This profile needs credentials that are not saved";
    if (lower.indexOf("no suitable device") >= 0
            || lower.indexOf("strictly unmanaged") >= 0)
        return "No available device can carry this connection";
    if (lower.indexOf("ip configuration could not be reserved") >= 0)
        return "The network did not hand out an IP address";
    if (lower.indexOf("unknown connection") >= 0
            || lower.indexOf("not found") >= 0)
        return "That saved profile no longer exists";
    if (lower.indexOf("timed out") >= 0 || lower.indexOf("timeout") >= 0)
        return "The connection attempt timed out";
    var lines = raw.split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].replace(/^Error:\s*/i, "").trim();
        if (line !== "")
            return line;
    }
    return "The network action failed";
}

function parseDeviceInfo(text) {
    var info = { ip: "", gateway: "", dns: [], mac: "", connection: "" };
    var lines = String(text).trim().split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i];
        var split = line.indexOf(":");
        if (split < 0)
            continue;
        var key = line.substring(0, split).replace(/\[[0-9]+\]$/, "");
        var value = line.substring(split + 1);
        if (key === "IP4.ADDRESS")
            info.ip = value.split("/")[0];
        else if (key === "IP4.GATEWAY")
            info.gateway = value;
        else if (key === "IP4.DNS")
            info.dns.push(value.split("#")[0]);
        else if (key === "GENERAL.HWADDR")
            info.mac = value;
        else if (key === "GENERAL.CONNECTION") {
            // A profile name may contain escaped colons.
            info.connection = value.replace(/\\:/g, ":").replace(/\\\\/g, "\\");
        }
    }
    return info;
}

function bandFromFrequency(value) {
    var mhz = parseInt(value);
    if (!isFinite(mhz) || mhz <= 0)
        return "";
    if (mhz >= 5925)
        return "6 GHz";
    if (mhz >= 4900)
        return "5 GHz";
    if (mhz >= 2400)
        return "2.4 GHz";
    return "";
}

// Band and advertised rate per SSID, from a fixed `nmcli wifi list` field
// order of SSID:FREQ:RATE. Rate is kept as a plain string so the panel does
// not have to format it again.
function parseWifiScan(text) {
    var map = {};
    var rank = { "2.4 GHz": 1, "5 GHz": 2, "6 GHz": 3 };
    var lines = String(text).trim().split("\n");
    for (var i = 0; i < lines.length; i++) {
        var parts = lines[i].split(":");
        if (parts.length < 3)
            continue;
        var rate = parts[parts.length - 1].replace(" Mbit/s", " Mbps");
        var frequency = parts[parts.length - 2];
        var ssid = parts.slice(0, parts.length - 2).join(":")
                   .replace(/\\:/g, ":").replace(/\\\\/g, "\\");
        var band = bandFromFrequency(frequency);
        if (ssid === "" || band === "")
            continue;
        var seen = map[ssid];
        if (!seen || rank[band] > rank[seen.band])
            map[ssid] = { "band": band, "rate": rate };
    }
    return map;
}
