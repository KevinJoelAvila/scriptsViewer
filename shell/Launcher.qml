pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root
    required property var service
    required property var shell

    property var matches: []

    IpcHandler {
        target: "io.github.kevinjoelavila.script-viewer"
        function toggle(): void { window.visible ? window.hide() : window.show() }
    }

    Connections {
        target: service
        function onInvoke() { window.show() }
    }

    Window {
        id: window
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        width: 720
        height: Math.min(560, 60 + 44 * Math.max(1, root.matches.length))

        onVisibleChanged: if (visible) { input.text = ""; input.forceActiveFocus() }

        function show() { root.refresh(); window.visible = true }
        function hide() { window.visible = false }

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: shell.background || "transparent"
            border.color: shell.foreground || "#ffffff"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 8

                TextField {
                    id: input
                    Layout.fillWidth: true
                    placeholderText: "Search scripts..."
                    color: shell.foreground || "#ffffff"
                    onTextChanged: root.refresh()
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.matches
                    currentIndex: list.activeFocus ? 0 : -1

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        width: list.width
                        height: 44
                        radius: 4
                        color: index === list.currentIndex ? (shell.barForeground || "#ffffff") : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 12

                            Text {
                                Layout.preferredWidth: 240
                                text: row.modelData.label
                                color: shell.foreground || "#ffffff"
                                font.family: shell.fontFamily || "sans-serif"
                                font.pixelSize: 14
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: row.modelData.description
                                color: shell.foreground ? Qt.darker(shell.foreground, 0.6) : "#aaaaaa"
                                font.family: shell.fontFamily || "sans-serif"
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignRight
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: { service.run(row.modelData.path); window.hide() }
                        }
                    }

                    keyNavigationEnabled: true
                    Keys.onReturnPressed: {
                        if (list.currentIndex >= 0) {
                            service.run(list.currentItem.modelData.path)
                            window.hide()
                        }
                    }
                    Keys.onEscapePressed: window.hide()
                }
            }
        }
    }

    function refresh() {
        const q = input.text.trim().toLowerCase()
        const out = []
        for (let i = 0; i < service.scriptModel.count; i++) {
            const e = service.scriptModel.get(i)
            if (!q || e.label.toLowerCase().includes(q) || e.description.toLowerCase().includes(q))
                out.push(e)
        }
        root.matches = out
    }
}
