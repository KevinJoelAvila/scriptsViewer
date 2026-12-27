import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.Commons as Commons

OverlayWindow {
    id: root
    property string activeScript: ""
    property bool filterChanged: false
    property string _filter: ""
    property var _scripts: []

    property var scripts: {
        var result = []
        var baseDir = Qt.resolvedUrl("../.local/bin/").toLocalFile()
        // Fallback: read from environment or known path
        var homeDir = QtQuick FileManager.homeDirectory
        var scriptsPath = homeDir + "/.local/bin"
        var dir = new FileManager.Dir(scriptsPath)
        if (dir.exists) {
            var entries = dir.entryNames
            for (var i = 0; i < entries.length; i++) {
                var entry = entries[i]
                if (!entry.endsWith(".sh") && !entry.endsWith(".bash")) continue
                if (entry.startsWith(".")) continue
                var filePath = scriptsPath + "/" + entry
                var content = ""
                try {
                    var file = new File(filePath)
                    if (file.open(File.ReadOnly)) {
                        content = file.readAll()
                        file.close()
                    }
                } catch(e) {
                    content = ""
                }
                var scName = ""
                var scDesc = ""
                var lines = content.split("\n")
                for (var l = 0; l < lines.length; l++) {
                    var line = lines[l]
                    var nameMatch = line.match(/scName\s*=\s*"([^"]+)"/)
                    if (nameMatch) scName = nameMatch[1]
                    var descMatch = line.match(/scDescription\s*=\s*"([^"]+)"/)
                    if (descMatch) scDesc = descMatch[1]
                    if (scName && scDesc) break
                }
                if (!scName) scName = entry
                if (!scDesc) scDesc = ""
                result.push({
                    name: scName,
                    description: scDesc,
                    path: filePath,
                    file: entry
                })
            }
        }
        return result
    }

    function filterScripts(query) {
        if (!query || query.length === 0) return root.scripts
        var lower = query.toLowerCase()
        var filtered = []
        for (var i = 0; i < root.scripts.length; i++) {
            var s = root.scripts[i]
            if (s.name.toLowerCase().indexOf(lower) !== -1 ||
                s.description.toLowerCase().indexOf(lower) !== -1 ||
                s.file.toLowerCase().indexOf(lower) !== -1) {
                filtered.push(s)
            }
        }
        return filtered
    }

    function runScript(script) {
        root.activeScript = script.path
        Quickshell.execDetached(["bash", script.path])
        root.hide()
    }

    Component.onCompleted: {
        root._scripts = root.scripts
    }

    property var filteredScripts: filterScripts(root._filter)

    LayerShell {
        anchor: LayerShell.Anchor.Center
        monitor: root.monitor
        namespace: "script-viewer"
        exclusivity: LayerShell.Exclusivity.Exclusive
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"

        Rectangle {
            width: Math.min(root.width * 0.5, 600)
            height: Math.min(root.height * 0.7, 500)
            anchors.centerIn: parent

            radius: Style.cornerRadius
            color: Style.surface("menu")
            border.color: Border.surfaceSpec("menu", root).color
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Style.spacing.medium

                // Search input
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40

                    TextField {
                        id: filterInput
                        anchors.fill: parent
                        anchors.margins: Style.spacing.small
                        placeholderText: qsTr("Search scripts...")
                        font: Style.font.menuFamily
                        color: root.barForeground
                        selectedColor: Style.color.accent
                        selectionColor: Style.color.accent + "40"
                        background: Rectangle {
                            radius: Style.cornerRadius
                            color: Style.color.surfaceBase
                            border.color: Style.color.borderMuted
                            border.width: 1
                        }
                        onAccepted: {
                            if (filteredScripts.length > 0) {
                                runScript(filteredScripts[0])
                            } else {
                                root.hide()
                            }
                        }
                    }
                }

                // Script list
                ListView {
                    id: scriptList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: filteredScripts
                    clip: true

                    delegate: ScriptItem {
                        script: modelData
                        onActivated: {
                            runScript(script)
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }

                    focus: true
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            root.hide()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (scriptList.currentIndex >= 0 && scriptList.currentIndex < filteredScripts.length) {
                                runScript(filteredScripts[scriptList.currentIndex])
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Down) {
                            scriptList.currentIndex = Math.min(scriptList.currentIndex + 1, filteredScripts.length - 1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            scriptList.currentIndex = Math.max(scriptList.currentIndex - 1, 0)
                            event.accepted = true
                        }
                    }
                }

                // Status bar
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24

                    Text {
                        anchors.fill: parent
                        anchors.margins: Style.spacing.small
                        text: filteredScripts.length + " script" + (filteredScripts.length !== 1 ? "s" : "") + " found"
                        font: Style.font.menuFamily
                        color: Style.color.textMuted
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }

    function open(payloadJson) {
        _filter = ""
        filterInput.focus = true
        scriptList.currentIndex = 0
        root.show()
    }

    function close() {
        root.hide()
        _filter = ""
    }
}
