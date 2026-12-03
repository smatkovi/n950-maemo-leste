import QtQuick 2.6
import Qt5MozillaNext153 1.0

Rectangle {
    id: root
    color: "white"
    width: 854
    height: 480

    Rectangle {
        id: bar
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 48
        color: "#202020"

        Row {
            id: buttons
            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 6 }
            spacing: 6
            Repeater {
                model: [
                    { label: "‹", act: function() { web.goBack() } },
                    { label: "›", act: function() { web.goForward() } },
                    { label: web.loading ? "×" : "↻", act: function() { web.loading ? web.stop() : web.reload() } }
                ]
                Rectangle {
                    width: 40; height: 36; radius: 4; color: "#404040"
                    Text { anchors.centerIn: parent; text: modelData.label; color: "white"; font.pixelSize: 24 }
                    MouseArea { anchors.fill: parent; onClicked: modelData.act() }
                }
            }
        }

        Rectangle {
            id: closeButton
            anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 6 }
            width: 40; height: 36; radius: 4; color: "#404040"
            Text { anchors.centerIn: parent; text: "✕"; color: "white"; font.pixelSize: 22 }
            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
        }

        Rectangle {
            id: settingsButton
            anchors { right: closeButton.left; verticalCenter: parent.verticalCenter; rightMargin: 6 }
            width: 40; height: 36; radius: 4; color: settingsPanel.visible ? "#3080ff" : "#404040"
            Text { anchors.centerIn: parent; text: "⚙"; color: "white"; font.pixelSize: 22 }
            MouseArea { anchors.fill: parent; onClicked: settingsPanel.visible = !settingsPanel.visible }
        }

        // to Hildon's task switcher (the open applications), the shell stays
        Rectangle {
            id: switcherButton
            anchors { right: settingsButton.left; verticalCenter: parent.verticalCenter; rightMargin: 6 }
            width: 40; height: 36; radius: 4; color: "#404040"
            Text { anchors.centerIn: parent; text: "▦"; color: "white"; font.pixelSize: 22 }
            MouseArea { anchors.fill: parent; onClicked: hildon.taskSwitcher() }
        }

        Rectangle {
            anchors { left: buttons.right; right: switcherButton.left; verticalCenter: parent.verticalCenter; leftMargin: 6; rightMargin: 6 }
            height: 36; radius: 4; color: "white"
            TextInput {
                id: address
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                font.pixelSize: 20
                clip: true
                text: web.url
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
                onAccepted: {
                    var u = text.trim()
                    if (u.indexOf("://") < 0 && u.indexOf("about:") !== 0)
                        u = "https://" + u
                    shellSettings.pageHost(root.hostOf(u))
                    web.url = u
                    web.forceActiveFocus()
                }
            }
        }

        Rectangle {
            anchors { left: parent.left; bottom: parent.bottom }
            height: 3; color: "#3080ff"
            width: web.loading ? parent.width * web.loadProgress / 100 : 0
        }
    }

    // Ctrl+L: into the address line with its text selected, as in desktop browsers
    Shortcut {
        sequence: "Ctrl+L"
        context: Qt.ApplicationShortcut
        onActivated: {
            address.forceActiveFocus()
            address.selectAll()
        }
    }

    // the host of an http(s) address, "" for anything else
    function hostOf(url) {
        var m = /^https?:\/\/([^\/:?#]+)/i.exec(String(url))
        return m ? m[1].toLowerCase() : ""
    }

    // JavaScript is switched per site: a page that arrives through a link or
    // a redirect at a site with the other setting is loaded once more with it
    Connections {
        target: web
        onUrlChanged: {
            if (shellSettings.pageHost(root.hostOf(web.url)))
                web.reload()
        }
    }
    Connections {
        target: shellSettings
        onReloadWanted: web.reload()
    }

    QmlMozView {
        id: web
        objectName: "web"
        nativeWindow: contentWindow
        anchors { left: parent.left; right: parent.right; top: bar.bottom; bottom: parent.bottom }
        active: true
        focus: true
        // The N950's screen is landscape; qtmozembed otherwise sizes Gecko's
        // window for a portrait-native (Sailfish) screen, transposed.
        orientation: Qt.LandscapeOrientation
        Component.onCompleted: web.url = startUrl
    }

    // the shell's switches, over the page's top right corner
    Rectangle {
        id: settingsPanel
        objectName: "settingsPanel"
        visible: false
        z: 1
        anchors { right: parent.right; top: bar.bottom }
        width: 360
        height: switches.height + 12
        color: "#303030"
        MouseArea { anchors.fill: parent }

        Column {
            id: switches
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 6 }
            Repeater {
                model: [
                    { label: "Animationen", key: "animations" },
                    { label: "Werbung blockieren", key: "adblock" },
                    { label: "JavaScript (diese Seite)", key: "scripts" },
                    { label: "Daten sparen (2G)", key: "dataSaver" }
                ]
                Item {
                    width: switches.width; height: 56
                    property bool on: shellSettings[modelData.key]
                    Text {
                        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                        text: modelData.label; color: "white"; font.pixelSize: 22
                    }
                    Rectangle {
                        id: track
                        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        width: 64; height: 32; radius: 16
                        color: parent.on ? "#3080ff" : "#606060"
                        Rectangle {
                            width: 28; height: 28; radius: 14; color: "white"
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.parent.on ? parent.width - width - 2 : 2
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: shellSettings[modelData.key] = !parent.on
                    }
                }
            }
        }
    }

    Timer {
        id: swipeStep
        property int step: 0
        interval: 30
        repeat: true
        onTriggered: {
            var x = web.width / 2, y0 = web.height - 40, y1 = 40
            if (step === 0) {
                web.synthTouchBegin([Qt.point(x, y0)])
            } else if (step < 10) {
                web.synthTouchMove([Qt.point(x, y0 + (y1 - y0) * step / 10)])
            } else {
                web.synthTouchEnd([Qt.point(x, y1)])
                stop()
            }
            step++
        }
    }
    Timer {
        id: swipes
        property int left: scrollTestSwipes
        interval: 2000
        repeat: true
        onTriggered: {
            if (left-- <= 0) {
                stop()
                return
            }
            swipeStep.step = 0
            swipeStep.start()
        }
    }
    Timer {
        interval: scrollTestStart * 1000
        running: scrollTestSwipes > 0
        onTriggered: swipes.start()
    }

    // EMBEDLITE_SHELL_PINCHTEST=<seconds>: two fingers move apart once
    Timer {
        id: pinchStep
        property int step: 0
        interval: 30
        repeat: true
        onTriggered: {
            var cx = web.width / 2, cy = web.height / 2, d = 40 + step * 14
            if (step === 0) {
                web.synthTouchBegin([Qt.point(cx - d, cy), Qt.point(cx + d, cy)])
            } else if (step < 12) {
                web.synthTouchMove([Qt.point(cx - d, cy), Qt.point(cx + d, cy)])
            } else {
                web.synthTouchEnd([Qt.point(cx - d, cy), Qt.point(cx + d, cy)])
                stop()
            }
            step++
        }
    }
    Timer {
        interval: pinchTestStart * 1000
        running: pinchTestStart > 0
        onTriggered: { pinchStep.step = 0; pinchStep.start() }
    }
}
