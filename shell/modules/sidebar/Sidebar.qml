import QtQuick
import Quickshell
import Quickshell.Wayland
import "../widgets"
import "../../services"

OverlayHost {
    id: win

    required property var barWindow

    screen: barWindow ? barWindow.screen : null
    onThisScreen: {
        const want = UiMode.sidebarScreen;
        const mine = barWindow && barWindow.screen ? `${barWindow.screen.name}` : "";
        if (!want.length)
            return Compositor.isScreenFocused(barWindow ? barWindow.screen : null);
        return mine === want;
    }
    open: UiMode.sidebarOpen && onThisScreen
    layerName: "tanjun-sidebar"
    keepMapped: true
    dismissOthers: true
    contentOpacity: body.opacity
    // The drawer is the panel for the away-click test in OverlayHost, so a press
    // on it is never treated as a press away from it. It is also the item that
    // takes the keys.
    focusField: body
    readonly property int barTop: Theme.barEdge === "top" ? Theme.barThickness : 0
    readonly property int barBottom: Theme.barEdge === "bottom" ? Theme.barThickness : 0
    readonly property int barLeft: Theme.barEdge === "left" ? Theme.barThickness : 0
    readonly property int maxH: {
        const s = barWindow && barWindow.screen;
        if (!s)
            return 720;
        return Math.max(240, s.height - barTop - barBottom - 8);
    }

    onOpenChanged: {
        body.revealed = open;
        if (!open) {
            body.cpuOpen = false;
            body.presetsOpen = false;
            UiMode.wallsOpen = false;
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: win.open
        onActivated: {
            if (UiMode.wallsOpen)
                UiMode.wallsOpen = false;
            else
                UiMode.closeMenus();
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: win.open
        onClicked: UiMode.closeMenus()
    }

    // `OverlayHost` reads its panel delegate from `body.children[0]`, so the
    // drawer has to be the first child: a full-size click-catcher ahead of it
    // would claim that slot and every press on the drawer itself would count as
    // a press away. A press that lands on the sidebar is not a press away —
    // it has already been routed to whichever control sits under it, and the
    // rest is the drawer's own background.
    Item {
        id: body
        property bool revealed: false
        // Open progress, driven by the drawer itself rather than by a Behavior on
        // x: the drawer must always start fully off-screen and travel in, instead
        // of appearing at its final spot and only then animating. Setting the
        // state first and letting one animation run from 0 -> 1 makes the slide
        // the first thing you see, on every preset.
        property real reveal: win.open ? 1 : 0
        x: Math.round(win.barLeft - width * (1 - reveal))
        y: win.barTop
        width: 320
        height: win.maxH
        opacity: reveal
        focus: true

        function reportSlide() {
            UiMode.sidebarX = x;
            UiMode.sidebarW = width;
            UiMode.sidebarFromX = win.barLeft - width;
            UiMode.sidebarEdge = "left";
        }

        Component.onCompleted: Qt.callLater(() => {
            reportSlide();
            revealed = win.open;
        })
        // Report while the drawer is on screen only: a closed drawer needs no
        // per-frame updates, an open one has to track its own position.
        onXChanged: if (revealed) reportSlide()
        onWidthChanged: reportSlide()
        onRevealedChanged: reportSlide()

        Behavior on reveal {
            enabled: Motion.ready
            NumberAnimation {
                duration: win.open ? Motion.panel : Motion.pop
                // The drawer travels along x, so an overshoot ease (`enterEase`
                // is OutBack for snappy/soft) would push it past its resting
                // place and pull it back. That reads as a jump, not a slide.
                easing.type: win.open ? Motion.easeOut : Motion.easeIn
            }
        }
        Keys.onEscapePressed: {
            if (UiMode.wallsOpen)
                UiMode.wallsOpen = false;
            else
                UiMode.closeMenus();
        }
                property bool cpuOpen: false
                property bool netOpen: true
                property bool presetsOpen: false

                // The drawer's background. It only ever sees presses that missed
                // a control, and it has to consume them: an unaccepted click
                // travels on to the overlay's catch-away area, which closes the
                // sidebar.
                MouseArea {
                    anchors.fill: parent
                    onClicked: event => event.accepted = true
                }

                Face {
                    job: "plane"
                    attach: true
                    frosted: true
                    anchors.fill: parent
                }

            Flickable {
                id: flick
                anchors.fill: parent
                anchors.margins: 14
                contentWidth: width
                contentHeight: col.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: col
                        width: parent.width
                        spacing: 16

                        SideBlock {
                            Row {
                                width: parent.width
                                spacing: 8

                                Column {
                                    id: mark
                                    spacing: 0
                                    BarText {
                                        text: Theme.tan
                                        role: "seal"
                                        px: 20
                                    }
                                    BarText {
                                        text: Theme.jun
                                        role: "seal"
                                        px: 20
                                    }
                                }

                                Column {
                                    width: parent.width - mark.implicitWidth - 8
                                    spacing: 2

                                    Item {
                                        width: parent.width
                                        height: 32
                                        BarText {
                                            anchors.left: parent.left
                                            anchors.right: sess.left
                                            anchors.rightMargin: 6
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: Host.user.length ? Host.user : ""
                                            px: 13
                                            wrapMode: Text.NoWrap
                                            elide: Text.ElideRight
                                        }
                                        Row {
                                            id: sess
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 2
                                            BarButton {
                                                implicitWidth: 32
                                                implicitHeight: 32
                                                onClicked: Lock.request()
                                                BarText {
                                                    text: ""
                                                    icon: true
                                                    px: 15
                                                }
                                            }
                                            BarButton {
                                                implicitWidth: 32
                                                implicitHeight: 32
                                                onClicked: Compositor.exitSession()
                                                BarText {
                                                    text: "󰍃"
                                                    icon: true
                                                    px: 16
                                                }
                                            }
                                            BarButton {
                                                implicitWidth: 32
                                                implicitHeight: 32
                                                onClicked: Quickshell.execDetached(["systemctl", "reboot"])
                                                BarText {
                                                    text: "󰜉"
                                                    icon: true
                                                    px: 16
                                                }
                                            }
                                            BarButton {
                                                implicitWidth: 32
                                                implicitHeight: 32
                                                onClicked: {
                                                    UiMode.closeMenus();
                                                    Quickshell.execDetached(["systemctl", "poweroff"]);
                                                }
                                                BarText {
                                                    text: ""
                                                    icon: true
                                                    px: 16
                                                }
                                            }
                                        }
                                    }

                                    BarText {
                                        width: parent.width
                                        text: Time.dateShort + (Host.machine.length ? "  ·  " + Host.machine : "")
                                        sub: true
                                        px: 11
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        PlayerCard {
                            width: parent.width
                            artSize: 64
                            live: win.open
                        }

                        SideBlock {
                            title: "host"
                            Row {
                                spacing: 12
                                width: parent.width
                                Meter {
                                    width: (parent.width - 12) / 2
                                    icon: ""
                                    value: Host.cpuText
                                    ratio: Host.cpu / 100
                                    fill: Host.cpu >= 90 ? Theme.critical : Theme.accent
                                    danger: Host.cpu >= 90
                                    interactive: false
                                    iconClickable: true
                                    onIconClicked: body.cpuOpen = !body.cpuOpen
                                }
                                Meter {
                                    width: (parent.width - 12) / 2
                                    icon: ""
                                    value: Host.ramText
                                    ratio: Host.ramRatio
                                    fill: Host.ramRatio >= 0.9 ? Theme.critical : Theme.accent
                                    danger: Host.ramRatio >= 0.9
                                    interactive: false
                                }
                            }
                            Column {
                                visible: body.cpuOpen && Host.corePct.length > 0
                                width: parent.width
                                spacing: 3
                                BarText {
                                    text: Host.cpuTip
                                    sub: true
                                    px: 10
                                    width: parent.width
                                    wrapMode: Text.Wrap
                                }
                                Repeater {
                                    model: Host.corePct
                                    Row {
                                        required property var modelData
                                        required property int index
                                        width: parent.width
                                        spacing: 6
                                        BarText {
                                            text: `${index}`
                                            sub: true
                                            px: 10
                                            width: 16
                                        }
                                        VolumeBar {
                                            width: parent.width - 52
                                            value: Number(modelData) / 100
                                            interactive: false
                                            fill: Number(modelData) >= 90 ? Theme.critical : Theme.accent
                                        }
                                        BarText {
                                            text: `${Math.round(Number(modelData))}`
                                            px: 10
                                            width: 24
                                            horizontalAlignment: Text.AlignRight
                                        }
                                    }
                                }
                            }
                            Column {
                                width: parent.width
                                spacing: 4
                                Row {
                                    spacing: 8
                                    width: parent.width
                                    Item {
                                        width: 16
                                        height: 16
                                        BarText {
                                            anchors.centerIn: parent
                                            text: Net.connected ? "󰤨" : "󰤭"
                                            icon: true
                                            px: 13
                                            color: Net.vpnUp ? Theme.accent : (Net.connected ? Theme.fg : Theme.fgSub)
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: body.netOpen = !body.netOpen
                                        }
                                    }
                                    BarText {
                                        text: Net.vpnUp ? (Net.text + "  ·  vpn " + Net.vpn) : Net.text
                                        px: 12
                                        color: Net.vpnUp ? Theme.accent : Theme.fg
                                        width: parent.width - 24
                                        elide: Text.ElideRight
                                    }
                                }
                                Row {
                                    visible: body.netOpen
                                    width: parent.width
                                    spacing: 12
                                    Row {
                                        width: (parent.width - 12) / 2
                                        spacing: 6
                                        BarText {
                                            text: ""
                                            icon: true
                                            px: 13
                                        }
                                        BarText {
                                            width: parent.width - 22
                                            text: Host.downText
                                            px: 12
                                            horizontalAlignment: Text.AlignRight
                                        }
                                    }
                                    Row {
                                        width: (parent.width - 12) / 2
                                        spacing: 6
                                        BarText {
                                            text: ""
                                            icon: true
                                            px: 13
                                        }
                                        BarText {
                                            width: parent.width - 22
                                            text: Host.upText
                                            px: 12
                                            horizontalAlignment: Text.AlignRight
                                        }
                                    }
                                }
                            }
                            Repeater {
                                model: Host.procs
                                Item {
                                    required property var modelData
                                    width: parent.width
                                    height: 16
                                    BarText {
                                        anchors.left: parent.left
                                        anchors.right: procCpu.left
                                        anchors.rightMargin: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.name
                                        px: 11
                                        elide: Text.ElideRight
                                    }
                                    BarText {
                                        id: procCpu
                                        anchors.right: procKill.left
                                        anchors.rightMargin: 6
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 40
                                        text: `${modelData.cpu}`
                                        sub: true
                                        px: 11
                                        horizontalAlignment: Text.AlignRight
                                    }
                                    Item {
                                        id: procKill
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 16
                                        height: 16
                                        BarText {
                                            anchors.centerIn: parent
                                            text: "󰅖"
                                            icon: true
                                            px: 11
                                            color: Theme.fgSub
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Host.killProc(modelData.pid)
                                        }
                                    }
                                }
                            }
                        }

                        SideBlock {
                            title: "desk"
                            Meter {
                                icon: ""
                                width: parent.width
                                label: "audio"
                                value: Audio.label
                                ratio: Audio.volume
                                fill: Audio.muted ? Theme.critical : Theme.accent
                                danger: Audio.muted
                                onMoved: v => Audio.setVolume(v)
                            }
                            Meter {
                                visible: Audio.source
                                width: parent.width
                                icon: ""
                                label: "mic"
                                value: Audio.micLabel
                                ratio: Audio.micVolume
                                fill: Audio.micMuted ? Theme.critical : Theme.accent
                                danger: Audio.micMuted
                                onMoved: v => Audio.setMicVolume(v)
                            }
                            Meter {
                                icon: "󰃠"
                                width: parent.width
                                label: "light"
                                value: Backlight.percent < 0 ? "—" : Backlight.percent + "%"
                                ratio: Backlight.percent < 0 ? 0 : Backlight.percent / 100
                                interactive: Backlight.percent >= 0
                                onMoved: v => Backlight.setPercent(v * 100)
                            }
                            Meter {
                                visible: Battery.ready
                                width: parent.width
                                icon: ""
                                label: Battery.charging ? "charging" : "battery"
                                value: Battery.percent + "%"
                                ratio: Battery.percent / 100
                                fill: Battery.percent <= 15 ? Theme.critical : Theme.accent
                                danger: Battery.percent <= 15
                                interactive: false
                            }
                            BarButton {
                                implicitWidth: parent.width
                                onClicked: UiMode.toggleDnd()
                                BarText {
                                    text: UiMode.dnd ? "dnd · on" : "dnd · off"
                                    px: 12
                                }
                            }
                            BarButton {
                                implicitWidth: parent.width
                                onClicked: UiMode.toggleSettings()
                                BarText {
                                    text: "settings"
                                    px: 12
                                }
                            }
                        }

                        SideBlock {
                            title: "skins"
                            Row {
                                width: parent.width
                                spacing: 4
                                BarButton {
                                    implicitWidth: parent.width - 52
                                    active: Theme.fromWall
                                    onClicked: {
                                        body.presetsOpen = false;
                                        Theme.setTheme("wall", "wall");
                                    }
                                    BarText {
                                        text: "From wall"
                                        px: 12
                                        color: Theme.fromWall ? Theme.accent : Theme.fg
                                    }
                                }
                                BarButton {
                                    implicitWidth: 48
                                    active: UiMode.wallsOpen
                                    onClicked: {
                                        UiMode.wallFolder = Theme.wallDir;
                                        UiMode.wallsOpen = true;
                                    }
                                    BarText {
                                        text: "pick"
                                        px: 11
                                    }
                                }
                            }
                            BarButton {
                                implicitWidth: parent.width
                                active: Config.theme.sampleWall
                                onClicked: {
                                    Config.theme.sampleWall = !Config.theme.sampleWall;
                                    Config.writeSparse();
                                }
                                BarText {
                                    text: Config.theme.sampleWall ? "colors · pull" : "colors · keep"
                                    px: 11
                                }
                            }
                            Column {
                                width: parent.width
                                spacing: 8
                                BarButton {
                                    implicitWidth: parent.width
                                    active: body.presetsOpen || !Theme.fromWall
                                    onClicked: body.presetsOpen = !body.presetsOpen
                                    BarText {
                                        text: body.presetsOpen ? "presets  ▾" : (!Theme.fromWall && Theme.label.length ? "presets  ·  " + Theme.label : "presets  ▸")
                                        px: 11
                                        color: !Theme.fromWall ? Theme.accent : Theme.fgSub
                                    }
                                }
                                Flow {
                                    visible: body.presetsOpen
                                    width: parent.width
                                    spacing: 4
                                    Repeater {
                                        model: Theme.presets
                                        delegate: BarButton {
                                            required property var modelData
                                            implicitWidth: 92
                                            active: Theme.name === modelData.name
                                            onClicked: Theme.setTheme(modelData.kind, modelData.name)
                                            BarText {
                                                text: modelData.label
                                                px: 11
                                                color: Theme.name === modelData.name ? Theme.accent : Theme.fg
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                WheelScroll {
                    anchors.fill: flick
                    flick: flick
                    visible: win.open && !UiMode.wallsOpen
                    enabled: win.open && !UiMode.wallsOpen
                }

                Loader {
                    id: wallLoad
                    anchors.fill: parent
                    active: UiMode.wallsOpen
                    source: "file://" + Quickshell.shellDir + "/modules/sidebar/WallPick.qml"
                    onLoaded: {
                        item.anchors.fill = wallLoad;
                        item.open = Qt.binding(() => UiMode.wallsOpen);
                        item.canceled.connect(() => {
                            UiMode.wallsOpen = false;
                        });
                        item.picked.connect(path => {
                            UiMode.wallsOpen = false;
                            Theme.setWallpaper(path);
                        });
                    }
                }
            }
        }

