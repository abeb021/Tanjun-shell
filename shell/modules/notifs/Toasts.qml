import QtQuick
import Quickshell
import Quickshell.Wayland
import "../widgets"
import "../../services"

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: toastWin
            required property var modelData
            screen: modelData
            // Held back while the notification menu is open: the menu shows the
            // same list, and the toasts would sit next to it.
            readonly property bool held: UiMode.popout === "notify"
            // Toasts live on the focused output only; otherwise every monitor
            // would draw the same stack.
            readonly property bool onThisScreen: Compositor.isScreenFocused(modelData)
            readonly property bool active: onThisScreen && !UiMode.dnd && !held && toast.count > 0
            visible: active || toast.opacity > 0.02
            color: "transparent"
            implicitWidth: 320
            implicitHeight: Math.min(320, Math.max(1, toast.contentHeight) + 4)
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "tanjun-toast"
            WlrLayershell.layer: WlrLayer.Overlay

            anchors {
                top: true
                right: true
            }
            margins.top: (Theme.barEdge === "top" ? Theme.barThickness : 0) + 8
            margins.right: (Theme.barEdge === "right" ? Theme.barThickness : 0) + 8

            ListView {
                id: toast
                anchors.fill: parent
                model: Notifs.toasts
                spacing: 6
                opacity: toastWin.active ? 1 : 0
                Behavior on opacity {
                    enabled: Motion.ready
                    NumberAnimation {
                        duration: Motion.fast
                        easing.type: Motion.easeOut
                    }
                }
                add: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Motion.fast
                        easing.type: Motion.enterEase
                    }
                    NumberAnimation {
                        property: "x"
                        from: Motion.toastX
                        to: 0
                        duration: Motion.pop
                        easing.type: Motion.enterEase
                    }
                }
                remove: Transition {
                    NumberAnimation {
                        property: "opacity"
                        to: 0
                        duration: Motion.fast
                        easing.type: Motion.easeIn
                    }
                    NumberAnimation {
                        property: "x"
                        to: Motion.toastX
                        duration: Motion.fast
                        easing.type: Motion.easeIn
                    }
                }
                displaced: Transition {
                    NumberAnimation {
                        properties: "y"
                        duration: Motion.fast
                        easing.type: Motion.easeOut
                    }
                }
                delegate: Face {
                    required property var modelData
                    job: "pop"
                    width: toast.width
                    implicitHeight: col.implicitHeight + 16
                    height: implicitHeight
                    MouseArea {
                        anchors.fill: parent
                        onClicked: modelData.dismiss()
                    }
                    Column {
                        id: col
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 8
                        spacing: 4
                        BarText {
                            visible: (modelData.appName || "").length && modelData.appName !== modelData.summary
                            text: modelData.appName || ""
                            role: "caption"
                            width: parent.width
                        }
                        BarText {
                            text: modelData.summary || modelData.appName
                            px: 12
                            width: parent.width
                        }
                        BarText {
                            text: modelData.body || ""
                            sub: true
                            px: 11
                            width: parent.width
                            elide: Text.ElideRight
                        }
                        Row {
                            visible: actRep.count > 0
                            spacing: 4
                            Repeater {
                                id: actRep
                                model: modelData.actions
                                BarButton {
                                    required property var modelData
                                    implicitWidth: Math.max(52, actLabel.implicitWidth + 12)
                                    onClicked: modelData.invoke()
                                    BarText {
                                        id: actLabel
                                        text: modelData.text
                                        px: 10
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
