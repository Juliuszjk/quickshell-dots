import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components/controls"

// NetworkAdvanced — editor for a saved Wi-Fi profile with the tabs and options of
// nm-connection-editor (General, Wi-Fi, Wi-Fi Security, Proxy, IPv4, IPv6), through
// nmcli, looked up by SSID → UUID. Fields are described in `tabs`; Apply writes only
// the properties the user changed, so untouched settings stay exactly as saved.
// Secrets are never read back: their fields stay empty and empty means unchanged.

Item {
    id: advancedRoot
    property var activeNetwork: null
    signal closeRequested()

    property int currentTab: 0

    property string uuid:     ""
    property var    raw:      ({})   // nmcli's view of the profile, "setting.property" → value
    property var    original: ({})   // field values as loaded
    property var    values:   ({})   // field values as edited
    property bool   busy:     false
    property string error:    ""
    // The pending save's token: marked dead when this view goes, so a reconnect
    // answering up to 30 s later doesn't touch a destroyed item
    property var    _pending: null
    Component.onDestruction: if (_pending) _pending.dead = true

    Connections {
        target: advancedRoot
        function onVisibleChanged() {
            if (advancedRoot.visible) {
                currentTab = 0
                loadDetails()
            }
        }
    }

    Connections {
        target: advancedRoot
        function onActiveNetworkChanged() {
            if (advancedRoot.visible) {
                loadDetails()
            }
        }
    }

    // ── VALUES ────────────────────────────────────────────────────────────────
    function val(key)       { return advancedRoot.values[key] ?? "" }
    function setVal(key, v) { const n = Object.assign({}, advancedRoot.values); n[key] = v; advancedRoot.values = n }
    function options(f)     { return typeof f.options === "function" ? f.options() : (f.options ?? []) }
    function label(f)       { return typeof f.label === "function" ? f.label() : f.label }
    function shown(f)       { return !f.show || f.show() }

    readonly property var _eapSecurity: ["dynamic-wep", "wpa-eap", "wpa-eap-suite-b-192"]
    function security()  { return val("_security") }
    function usesEap()   { return _eapSecurity.includes(security()) }
    function eapIs(list) { return usesEap() && list.includes(val("802-1x.eap")) }
    function ip4Is(list) { return list.includes(val("ipv4.method")) }
    function ip6Is(list) { return list.includes(val("ipv6.method")) }

    // Value of a field as the profile holds it now
    function loadField(f, raw) {
        if (f.load) return f.load(raw)
        if (f.type === "secret") return ""
        let v = raw[f.key] ?? f.def ?? ""
        if (v === "<hidden>") return ""
        if (f.type === "bool")   return v === "yes" ? "yes" : "no"
        if (f.type === "choice") v = v.split(" ")[0]   // flags may print as "1 (agent-owned)"
        if (f.empty !== undefined && v === f.empty) return ""
        return v
    }

    function securityFrom(raw) {
        const km = raw["802-11-wireless-security.key-mgmt"] ?? ""
        if (!km) {
            if (advancedRoot.uuid || !activeNetwork) return "none"
            if (Svc.Network.isEnterprise(activeNetwork)) return "wpa-eap"
            return Svc.Network.isSecure(activeNetwork) ? "wpa-psk" : "none"
        }
        if (km === "none") {
            const t = raw["802-11-wireless-security.wep-key-type"] ?? ""
            return t.startsWith("2") || t.startsWith("passphrase") ? "wep-passphrase" : "wep-key"
        }
        if (km === "ieee8021x")
            return raw["802-11-wireless-security.auth-alg"] === "leap" ? "leap" : "dynamic-wep"
        return km
    }

    function securityPairs(v) {
        const s = "802-11-wireless-security."
        switch (v) {
        case "none":           return []
        case "wep-key":        return [s + "key-mgmt", "none", s + "wep-key-type", "key"]
        case "wep-passphrase": return [s + "key-mgmt", "none", s + "wep-key-type", "passphrase"]
        case "leap":           return [s + "key-mgmt", "ieee8021x", s + "auth-alg", "leap"]
        case "dynamic-wep":    return [s + "key-mgmt", "ieee8021x", s + "auth-alg", "open"]
        default:               return [s + "key-mgmt", v, s + "auth-alg", ""]
        }
    }

    function loadDetails() {
        if (!activeNetwork) return
        const name = activeNetwork.name
        advancedRoot.error = ""
        Svc.Network.getProfileSettings(name, res => {
            if (!activeNetwork || activeNetwork.name !== name) return
            advancedRoot.uuid = res.uuid
            advancedRoot.raw  = res.settings
            const v = {}
            for (const tab of advancedRoot.tabs)
                for (const f of tab.fields) v[f.key] = loadField(f, res.settings)
            if (!res.uuid) {
                v["connection.id"]        = name
                v["802-11-wireless.ssid"] = name
            }
            advancedRoot.original = v
            advancedRoot.values   = Object.assign({}, v)
        })
    }

    // Only fields that are shown and differ from the saved profile, plus every
    // non-empty shown field the profile doesn't have yet (a new profile, or a
    // setting that appears with a new security type).
    function applyChanges() {
        if (!activeNetwork || advancedRoot.busy) return
        const pairs = []
        const seen  = {}
        for (const tab of advancedRoot.tabs) {
            for (const f of tab.fields) {
                if (seen[f.key] || !shown(f)) continue
                const v   = val(f.key)
                const had = f.had ? f.had(advancedRoot.raw) : (f.key in advancedRoot.raw)
                if (had ? v === (advancedRoot.original[f.key] ?? "") : v === "") continue
                seen[f.key] = true
                pairs.push(...(f.save ? f.save(v) : [f.key, v]))
            }
        }

        const before = advancedRoot.original["_security"]
        const after  = security()
        const removals = []
        if (advancedRoot.uuid && before !== "none" && after === "none") removals.push("802-11-wireless-security")
        if (advancedRoot.uuid && _eapSecurity.includes(before) && !_eapSecurity.includes(after)) removals.push("802-1x")

        if (pairs.length === 0 && removals.length === 0 && advancedRoot.uuid) {
            advancedRoot.closeRequested()
            return
        }

        advancedRoot.busy  = true
        advancedRoot.error = ""
        const pending = advancedRoot._pending = {}
        // Reconnects only a network that is connected now: a saved-but-inactive
        // profile is just written, never brought up (the shell doesn't switch
        // networks on its own)
        Svc.Network.saveProfileSettings(advancedRoot.uuid, activeNetwork.name, pairs, removals,
                                        activeNetwork.connected, res => {
            if (pending.dead) return
            advancedRoot._pending = null
            advancedRoot.busy = false
            if (!res.success) {
                advancedRoot.error = res.error || "nmcli failed"
                console.warn("Failed to save Wi-Fi profile:", res.error)
                loadDetails()   // a failed step may have saved the earlier ones
                return
            }
            advancedRoot.closeRequested()
        })
    }

    // ── FIELDS ────────────────────────────────────────────────────────────────
    // type: text | secret | number | bool | choice. choice options are [label, value];
    // custom: true adds a "Custom" entry with a text field. empty: the stored value
    // shown as an empty field (and empty saves NetworkManager's default). invert: the
    // switch shows the opposite of the property. load/save/had: computed fields.
    readonly property var flagOptions: [["Store for all users", "0"], ["Store for this user only", "1"],
                                        ["Ask every time", "2"], ["Not required", "4"]]
    readonly property var ip4Methods:  [["Automatic (DHCP)", "auto"], ["Manual", "manual"],
                                        ["Link-Local Only", "link-local"], ["Shared to other computers", "shared"],
                                        ["Disabled", "disabled"]]
    readonly property var ip6Methods:  [["Automatic", "auto"], ["Automatic, DHCP only", "dhcp"], ["Manual", "manual"],
                                        ["Link-Local Only", "link-local"], ["Shared to other computers", "shared"],
                                        ["Ignore", "ignore"], ["Disabled", "disabled"]]
    property var vpnOptions: [["None", ""]]

    readonly property var tabs: [
        { name: "General", fields: [
            { key: "connection.id", label: "Connection name", type: "text" },
            { key: "connection.autoconnect", label: "Connect automatically", type: "bool", def: "yes" },
            { key: "connection.autoconnect-priority", label: "Priority", type: "number", placeholder: "0",
              show: () => val("connection.autoconnect") === "yes" },
            { key: "_allUsers", label: "All users may connect to this network", type: "bool",
              load: raw => (raw["connection.permissions"] ?? "") === "" ? "yes" : "no",
              save: v => ["connection.permissions", v === "yes" ? "" : "user:" + Quickshell.env("USER")],
              had: () => advancedRoot.uuid !== "" },
            { key: "connection.secondaries", label: "Automatically connect to VPN", type: "choice",
              options: () => advancedRoot.vpnOptions },
            { key: "connection.metered", label: "Metered", type: "choice", def: "unknown",
              options: [["Automatic", "unknown"], ["Yes", "yes"], ["No", "no"]] },
            { key: "connection.zone", label: "Firewall zone", type: "text", placeholder: "Default" }
        ]},
        { name: "Wi-Fi", fields: [
            { key: "802-11-wireless.ssid", label: "SSID", type: "text" },
            { key: "802-11-wireless.mode", label: "Mode", type: "choice", def: "infrastructure",
              options: [["Client", "infrastructure"], ["Hotspot", "ap"], ["Ad-hoc", "adhoc"], ["Mesh", "mesh"]] },
            { key: "802-11-wireless.band", label: "Band", type: "choice",
              options: [["Automatic", ""], ["A (5 GHz)", "a"], ["B/G (2.4 GHz)", "bg"], ["6 GHz", "6GHz"]] },
            { key: "802-11-wireless.channel", label: "Channel", type: "number", empty: "0", placeholder: "default",
              show: () => val("802-11-wireless.band") !== "" },
            { key: "802-11-wireless.bssid", label: "BSSID", type: "choice", custom: true,
              options: () => [["None", ""]].concat((advancedRoot.raw["802-11-wireless.seen-bssids"] ?? "")
                                 .split(",").filter(b => b).map(b => [b, b])) },
            { key: "connection.interface-name", label: "Device", type: "text", placeholder: "Any" },
            { key: "802-11-wireless.mac-address", label: "Device MAC address", type: "text", placeholder: "Any" },
            { key: "802-11-wireless.cloned-mac-address", label: "Cloned MAC address", type: "choice", custom: true,
              options: [["Default", ""], ["Preserve", "preserve"], ["Permanent", "permanent"], ["Random", "random"],
                        ["Stable", "stable"], ["Stable per SSID", "stable-ssid"]] },
            { key: "802-11-wireless.mtu", label: "MTU", type: "number", empty: "auto", placeholder: "automatic",
              unit: "bytes" },
            { key: "802-11-wireless.hidden", label: "Hidden network", type: "bool" }
        ]},
        { name: "Security", fields: [
            { key: "_security", label: "Security", type: "choice",
              options: [["None", "none"], ["WPA & WPA2 Personal", "wpa-psk"], ["WPA3 Personal", "sae"],
                        ["WEP 40/128-bit Key (Hex or ASCII)", "wep-key"], ["WEP 128-bit Passphrase", "wep-passphrase"],
                        ["LEAP", "leap"], ["Dynamic WEP (802.1X)", "dynamic-wep"],
                        ["WPA & WPA2 Enterprise", "wpa-eap"], ["WPA3 Enterprise", "wpa-eap-suite-b-192"],
                        ["Enhanced Open (OWE)", "owe"]],
              load: raw => advancedRoot.securityFrom(raw),
              save: v => advancedRoot.securityPairs(v),
              had: () => advancedRoot.uuid !== "" },

            // Personal
            { key: "802-11-wireless-security.psk", label: "Password", type: "secret",
              show: () => ["wpa-psk", "sae"].includes(security()) },
            { key: "802-11-wireless-security.psk-flags", label: "Password storage", type: "choice", def: "0",
              options: () => advancedRoot.flagOptions, show: () => ["wpa-psk", "sae"].includes(security()) },

            // WEP
            { key: "_wepKey", label: () => security() === "wep-key" ? "Key" : "Passphrase", type: "secret",
              load: () => "", had: () => true,
              save: v => ["802-11-wireless-security.wep-key" + (val("802-11-wireless-security.wep-tx-keyidx") || "0"), v],
              show: () => security().startsWith("wep-") },
            { key: "802-11-wireless-security.wep-key-flags", label: "Key storage", type: "choice", def: "0",
              options: () => advancedRoot.flagOptions, show: () => security().startsWith("wep-") },
            { key: "802-11-wireless-security.wep-tx-keyidx", label: "WEP index", type: "choice", def: "0",
              options: [["1 (Default)", "0"], ["2", "1"], ["3", "2"], ["4", "3"]],
              show: () => security().startsWith("wep-") },
            { key: "802-11-wireless-security.auth-alg", label: "Authentication", type: "choice",
              options: [["Open System", "open"], ["Shared Key", "shared"]],
              show: () => security().startsWith("wep-") },

            // LEAP
            { key: "802-11-wireless-security.leap-username", label: "Username", type: "text",
              show: () => security() === "leap" },
            { key: "802-11-wireless-security.leap-password", label: "Password", type: "secret",
              show: () => security() === "leap" },
            { key: "802-11-wireless-security.leap-password-flags", label: "Password storage", type: "choice", def: "0",
              options: () => advancedRoot.flagOptions, show: () => security() === "leap" },

            // 802.1X
            { key: "802-1x.eap", label: "Authentication", type: "choice", def: "peap",
              load: raw => (raw["802-1x.eap"] || "peap").split(",")[0],
              options: () => security() === "wpa-eap-suite-b-192"
                  ? [["TLS", "tls"]]
                  : [["TLS", "tls"], ["LEAP", "leap"], ["PWD", "pwd"], ["FAST", "fast"],
                     ["Tunneled TLS", "ttls"], ["Protected EAP (PEAP)", "peap"]],
              show: () => usesEap() },
            { key: "802-1x.anonymous-identity", label: "Anonymous identity", type: "text",
              show: () => eapIs(["ttls", "peap", "fast"]) },
            { key: "802-1x.domain-suffix-match", label: "Domain", type: "text",
              show: () => eapIs(["tls", "ttls", "peap"]) },
            { key: "802-1x.ca-cert", label: "CA certificate", type: "text", placeholder: "/path/to/ca.pem",
              show: () => eapIs(["tls", "ttls", "peap"]) },
            { key: "802-1x.system-ca-certs", label: "Use system CA certificates", type: "bool",
              show: () => eapIs(["tls", "ttls", "peap"]) },
            { key: "802-1x.phase1-peapver", label: "PEAP version", type: "choice",
              options: [["Automatic", ""], ["Version 0", "0"], ["Version 1", "1"]],
              show: () => eapIs(["peap"]) },
            { key: "802-1x.phase1-fast-provisioning", label: "PAC provisioning", type: "choice",
              options: [["Disabled", "0"], ["Anonymous", "1"], ["Authenticated", "2"], ["Both", "3"]],
              show: () => eapIs(["fast"]) },
            { key: "802-1x.pac-file", label: "PAC file", type: "text", placeholder: "/path/to/file.pac",
              show: () => eapIs(["fast"]) },
            { key: "802-1x.phase2-auth", label: "Inner authentication", type: "choice", def: "mschapv2",
              options: () => val("802-1x.eap") === "fast"
                  ? [["GTC", "gtc"], ["MSCHAPv2", "mschapv2"]]
                  : [["MSCHAPv2", "mschapv2"], ["MD5", "md5"], ["GTC", "gtc"]],
              show: () => eapIs(["peap", "fast"]) },
            // TTLS keeps a non-EAP inner method in phase2-auth and an EAP one in phase2-autheap
            { key: "_ttlsInner", label: "Inner authentication", type: "choice",
              options: [["PAP", "auth:pap"], ["MSCHAP", "auth:mschap"], ["MSCHAPv2", "eap:mschapv2"],
                        ["MSCHAPv2 (no EAP)", "auth:mschapv2"], ["CHAP", "auth:chap"],
                        ["MD5", "eap:md5"], ["GTC", "eap:gtc"]],
              load: raw => raw["802-1x.phase2-autheap"] ? "eap:" + raw["802-1x.phase2-autheap"]
                                                        : "auth:" + (raw["802-1x.phase2-auth"] || "pap"),
              save: v => v.startsWith("eap:")
                  ? ["802-1x.phase2-autheap", v.slice(4), "802-1x.phase2-auth", ""]
                  : ["802-1x.phase2-auth", v.slice(5), "802-1x.phase2-autheap", ""],
              had: raw => "802-1x.eap" in raw,
              show: () => eapIs(["ttls"]) },
            { key: "802-1x.identity", label: () => val("802-1x.eap") === "tls" ? "Identity" : "Username",
              type: "text", show: () => usesEap() },
            { key: "802-1x.password", label: "Password", type: "secret",
              show: () => eapIs(["leap", "pwd", "fast", "ttls", "peap"]) },
            { key: "802-1x.password-flags", label: "Password storage", type: "choice", def: "0",
              options: () => advancedRoot.flagOptions, show: () => eapIs(["leap", "pwd", "fast", "ttls", "peap"]) },
            { key: "802-1x.client-cert", label: "User certificate", type: "text", placeholder: "/path/to/cert.pem",
              show: () => eapIs(["tls"]) },
            { key: "802-1x.private-key", label: "User private key", type: "text", placeholder: "/path/to/key.pem",
              show: () => eapIs(["tls"]) },
            { key: "802-1x.private-key-password", label: "Key password", type: "secret",
              show: () => eapIs(["tls"]) },
            { key: "802-1x.private-key-password-flags", label: "Key password storage", type: "choice", def: "0",
              options: () => advancedRoot.flagOptions, show: () => eapIs(["tls"]) }
        ]},
        { name: "Proxy", fields: [
            { key: "proxy.method", label: "Method", type: "choice", def: "none",
              options: [["None", "none"], ["Automatic", "auto"]] },
            { key: "proxy.browser-only", label: "For browser only", type: "bool",
              show: () => val("proxy.method") === "auto" },
            { key: "proxy.pac-url", label: "PAC URL", type: "text", placeholder: "http://example.com/proxy.pac",
              show: () => val("proxy.method") === "auto" },
            { key: "proxy.pac-script", label: "PAC script", type: "text", placeholder: "function FindProxyForURL(url, host) { … }",
              show: () => val("proxy.method") === "auto" }
        ]},
        { name: "IPv4", fields: [
            { key: "ipv4.method", label: "Method", type: "choice", def: "auto", options: () => advancedRoot.ip4Methods },
            { key: "ipv4.addresses", label: "Addresses", type: "text", placeholder: "192.168.1.10/24, …",
              show: () => ip4Is(["manual", "shared"]) },
            { key: "ipv4.gateway", label: "Gateway", type: "text", placeholder: "192.168.1.1",
              show: () => ip4Is(["manual"]) },
            { key: "ipv4.dns", label: "DNS", type: "text", placeholder: "1.1.1.1, 8.8.8.8",
              show: () => ip4Is(["auto", "manual"]) },
            { key: "ipv4.ignore-auto-dns", label: "Automatic DNS", type: "bool", invert: true,
              show: () => ip4Is(["auto"]) },
            { key: "ipv4.dns-search", label: "Search domains", type: "text", placeholder: "example.com, …",
              show: () => ip4Is(["auto", "manual"]) },
            { key: "ipv4.dhcp-client-id", label: "DHCP client ID", type: "text",
              show: () => ip4Is(["auto"]) },
            { key: "ipv4.may-fail", label: "Require IPv4 addressing for this connection to complete", type: "bool",
              invert: true, def: "yes", show: () => !ip4Is(["disabled"]) },
            { key: "ipv4.routes", label: "Routes", type: "text", placeholder: "10.0.0.0/8 192.168.1.1 100, …",
              show: () => ip4Is(["auto", "manual"]) },
            { key: "ipv4.route-metric", label: "Route metric", type: "number", empty: "-1", placeholder: "automatic",
              show: () => ip4Is(["auto", "manual"]) },
            { key: "ipv4.ignore-auto-routes", label: "Automatic routes", type: "bool", invert: true,
              show: () => ip4Is(["auto"]) },
            { key: "ipv4.never-default", label: "Use this connection only for resources on its network", type: "bool",
              show: () => ip4Is(["auto", "manual"]) }
        ]},
        { name: "IPv6", fields: [
            { key: "ipv6.method", label: "Method", type: "choice", def: "auto", options: () => advancedRoot.ip6Methods },
            { key: "ipv6.addresses", label: "Addresses", type: "text", placeholder: "2001:db8::10/64, …",
              show: () => ip6Is(["manual"]) },
            { key: "ipv6.gateway", label: "Gateway", type: "text", placeholder: "2001:db8::1",
              show: () => ip6Is(["manual"]) },
            { key: "ipv6.dns", label: "DNS", type: "text", placeholder: "2606:4700:4700::1111, …",
              show: () => ip6Is(["auto", "dhcp", "manual"]) },
            { key: "ipv6.ignore-auto-dns", label: "Automatic DNS", type: "bool", invert: true,
              show: () => ip6Is(["auto", "dhcp"]) },
            { key: "ipv6.dns-search", label: "Search domains", type: "text", placeholder: "example.com, …",
              show: () => ip6Is(["auto", "dhcp", "manual"]) },
            { key: "ipv6.addr-gen-mode", label: "IPv6 address generation", type: "choice",
              options: [["Default", "default"], ["Default or EUI64", "default-or-eui64"], ["EUI64", "eui64"],
                        ["Stable privacy", "stable-privacy"]],
              show: () => ip6Is(["auto", "dhcp", "link-local", "shared"]) },
            { key: "ipv6.ip6-privacy", label: "IPv6 privacy extensions", type: "choice", def: "-1",
              options: [["Default", "-1"], ["Disabled", "0"], ["Enabled, prefer public address", "1"],
                        ["Enabled, prefer temporary address", "2"]],
              show: () => ip6Is(["auto", "dhcp", "manual"]) },
            { key: "ipv6.may-fail", label: "Require IPv6 addressing for this connection to complete", type: "bool",
              invert: true, def: "yes", show: () => !ip6Is(["ignore", "disabled"]) },
            { key: "ipv6.routes", label: "Routes", type: "text", placeholder: "2001:db8::/32 2001:db8::1 100, …",
              show: () => ip6Is(["auto", "dhcp", "manual"]) },
            { key: "ipv6.route-metric", label: "Route metric", type: "number", empty: "-1", placeholder: "automatic",
              show: () => ip6Is(["auto", "dhcp", "manual"]) },
            { key: "ipv6.ignore-auto-routes", label: "Automatic routes", type: "bool", invert: true,
              show: () => ip6Is(["auto", "dhcp"]) },
            { key: "ipv6.never-default", label: "Use this connection only for resources on its network", type: "bool",
              show: () => ip6Is(["auto", "dhcp", "manual"]) }
        ]}
    ]

    // VPN profiles for "Automatically connect to VPN"
    Component.onCompleted: Svc.Network.run(["nmcli", "-t", "-f", "NAME,UUID,TYPE", "connection", "show"], r => {
        const vpns = [["None", ""]]
        for (const line of r.output.split("\n")) {
            const m = line.match(/^(.*):([0-9a-f-]{36}):(vpn|wireguard)$/)
            if (m) vpns.push([m[1].replace(/\\:/g, ":"), m[2]])
        }
        advancedRoot.vpnOptions = vpns
    })

    // ComboBox styled with Theme tokens
    component StyledComboBox : ComboBox {
        id: control
        font.family: Theme.textFont
        font.pixelSize: 14

        background: Rectangle {
            color: Theme.bgItem
            radius: 6
            border.width: 1
            border.color: control.activeFocus ? Theme.accent : Theme.outline
        }

        contentItem: Text {
            leftPadding: 10
            text: control.displayText
            font: control.font
            color: Theme.fgMain
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        indicator: Text {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅂"
            color: Theme.fgMuted
            font.family: Theme.iconFont
            font.pixelSize: 18
        }
    }

    component StyledTextField : TextField {
        id: input
        Layout.fillWidth: true
        font.family: Theme.textFont; font.pixelSize: 14; color: Theme.fgMain; padding: 10
        placeholderTextColor: Theme.fgMuted
        background: Rectangle { color: Theme.bgItem; radius: 6; border.width: 1; border.color: input.activeFocus ? Theme.accent : Theme.outline }
    }

    component FieldLabel : Text {
        color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14
        wrapMode: Text.WordWrap
        Layout.preferredWidth: 130
    }

    // ── FIELD ROWS ────────────────────────────────────────────────────────────
    // Loaded into a Loader that carries `field`
    Component {
        id: textRow
        RowLayout {
            readonly property var field: parent ? parent.field : null
            spacing: 10
            FieldLabel { text: field ? advancedRoot.label(field) : "" }
            StyledTextField {
                text: field ? advancedRoot.val(field.key) : ""
                placeholderText: field ? (field.placeholder ?? "") : ""
                validator: field && field.type === "number" ? intValidator : null
                onTextEdited: advancedRoot.setVal(field.key, text)
                IntValidator { id: intValidator }
            }
            Text {
                visible: field ? !!field.unit : false
                text: field ? (field.unit ?? "") : ""
                color: Theme.fgMuted; font.family: Theme.textFont; font.pixelSize: 14
            }
        }
    }

    Component {
        id: secretRow
        RowLayout {
            readonly property var field: parent ? parent.field : null
            spacing: 10
            FieldLabel { text: field ? advancedRoot.label(field) : "" }
            StyledTextField {
                id: secretInput
                property bool reveal: false
                text: field ? advancedRoot.val(field.key) : ""
                echoMode: reveal ? TextInput.Normal : TextInput.Password
                // Saved secrets aren't read back; leaving the field empty keeps them
                placeholderText: advancedRoot.uuid ? "Unchanged" : ""
                rightPadding: 40
                onTextEdited: advancedRoot.setVal(field.key, text)

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: secretInput.reveal ? "󰈉" : "󰈈"
                    color: Theme.fgMuted
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: secretInput.reveal = !secretInput.reveal
                    }
                }
            }
        }
    }

    Component {
        id: boolRow
        RowLayout {
            readonly property var field: parent ? parent.field : null
            readonly property bool on: field ? (advancedRoot.val(field.key) === "yes") !== !!field.invert : false
            spacing: 10
            Text {
                Layout.fillWidth: true
                text: field ? advancedRoot.label(field) : ""
                color: Theme.fgMain; font.family: Theme.textFont; font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
            Toggle {
                checked: on
                onToggled: advancedRoot.setVal(field.key, (!on) !== !!field.invert ? "yes" : "no")
            }
        }
    }

    Component {
        id: choiceRow
        ColumnLayout {
            id: choice
            readonly property var field: parent ? parent.field : null
            readonly property var opts: field ? advancedRoot.options(field).concat(field.custom ? [["Custom", null]] : []) : []
            readonly property string value: field ? advancedRoot.val(field.key) : ""
            readonly property int found: opts.findIndex(o => o[1] === value)
            // A value outside the list (a typed MAC/BSSID) shows as Custom
            property bool customMode: false
            readonly property int selected: field && field.custom && (customMode || (found < 0 && value !== ""))
                                         ? opts.length - 1 : found
            spacing: 8

            RowLayout {
                spacing: 10
                FieldLabel { text: choice.field ? advancedRoot.label(choice.field) : "" }
                StyledComboBox {
                    Layout.fillWidth: true
                    model: choice.opts.map(o => o[0])
                    currentIndex: choice.selected
                    onActivated: i => {
                        if (choice.opts[i][1] === null) { choice.customMode = true; return }
                        choice.customMode = false
                        advancedRoot.setVal(choice.field.key, choice.opts[i][1])
                    }
                }
            }
            RowLayout {
                visible: !!(choice.field && choice.field.custom) && choice.selected === choice.opts.length - 1
                spacing: 10
                FieldLabel { text: "" }
                StyledTextField {
                    text: choice.value
                    placeholderText: "AA:BB:CC:DD:EE:FF"
                    onTextEdited: advancedRoot.setVal(choice.field.key, text)
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 15

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            Repeater {
                model: advancedRoot.tabs.map(t => t.name)

                Rectangle {
                    Layout.fillWidth: true
                    height: 35
                    radius: 6
                    color: currentTab === index ? Theme.accent : (tabMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)

                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        color: currentTab === index ? Theme.fgOnAccent : Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 12
                        font.bold: currentTab === index
                    }

                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: currentTab = index
                    }
                }
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: currentTab

            Repeater {
                model: advancedRoot.tabs

                Flickable {
                    id: tabFlick
                    readonly property var tab: modelData
                    contentHeight: fieldColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 4 }

                    ColumnLayout {
                        id: fieldColumn
                        width: tabFlick.width - 10
                        spacing: 12

                        Repeater {
                            model: tabFlick.tab.fields

                            Loader {
                                readonly property var field: modelData
                                Layout.fillWidth: true
                                active: advancedRoot.shown(field)
                                visible: active
                                sourceComponent: field.type === "bool"   ? boolRow
                                               : field.type === "choice" ? choiceRow
                                               : field.type === "secret" ? secretRow
                                               : textRow
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: advancedRoot.error !== ""
            text: advancedRoot.error
            color: Theme.accentRed
            font.family: Theme.textFont
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Item { Layout.fillWidth: true }
            Rectangle {
                width: 100; height: 35; radius: 6
                color: cancelMouse.containsMouse ? Theme.bgItemHover : "transparent"
                border.color: Theme.outline; border.width: 1
                Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.fgMain; font.family: Theme.textFont; font.pixelSize: 14 }
                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor;
                    onClicked: advancedRoot.closeRequested()
                }
            }
            Rectangle {
                width: 100; height: 35; radius: 6
                color: applyMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
                opacity: advancedRoot.busy ? 0.5 : 1
                Text { anchors.centerIn: parent; text: advancedRoot.busy ? "Saving…" : "Apply"; color: Theme.fgOnAccent; font.family: Theme.textFont; font.pixelSize: 14; font.bold: true }
                MouseArea {
                    id: applyMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor;
                    onClicked: applyChanges()
                }
            }
        }
    }
}
