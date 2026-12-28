import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons

FloatingWindow {
    id: root

    // Estado
    property string activeScript: ""
    property string _filter: ""
    property var _scripts: []
    property var filteredScripts: []

    // Propiedades de estilo
    readonly property color barForeground: Style.color.text

    // ---------- Escaneo de scripts ----------
    onVisibleChanged: {
        if (visible && _scripts.length === 0) {
            scanScripts()
        }
    }

    function scanScripts() {
        _scripts = []
        var scriptsPath = Quickshell.env("HOME") + "/.local/bin"

        var scanner = new Process()
        scanner.command = ["ls", scriptsPath]
        scanner.stdout = new StdioCollector()
        scanner.running = true

        scanner.stdout.onStreamFinished = function() {
            var entries = this.text.split("\n")
            for (var i = 0; i < entries.length; i++) {
                var entry = entries[i].trim()
                if (!entry) continue
                if (!entry.endsWith(".sh") && !entry.endsWith(".bash")) continue
                if (entry.startsWith(".")) continue

                var filePath = scriptsPath + "/" + entry
                var contentProc = new Process()
                contentProc.command = ["cat", filePath]
                contentProc.stdout = new StdioCollector()
                contentProc.running = true

                contentProc.stdout.onStreamFinished = function() {
                    var scName = entry
                    var scDesc = ""
                    var lines = this.text.split("\n")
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
                    _scripts.push({
                        name: scName,
                        description: scDesc,
                        path: filePath,
                        file: entry
                    })
                }
            }

            // Después de leer todos, aplicamos filtro inicial
            root.applyFilter("")
        }
    }

    function applyFilter(query) {
        _filter = query || ""
        if (!_filter || _filter.length === 0) {
            filteredScripts = _scripts.slice()
        } else {
            var lower = _filter.toLowerCase()
            filteredScripts = []
            for (var i = 0; i < _scripts.length; i++) {
                var s = _scripts[i]
                if (s.name.toLowerCase().indexOf(lower) !== -1 ||
                    s.description.toLowerCase().indexOf(lower) !== -1 ||
                    s.file.toLowerCase().indexOf(lower) !== -1) {
                    filteredScripts.push(s)
                }
            }
        }
    }

    function runScript(script) {
        activeScript = script.path
        Quickshell.execDetached({
            command: ["bash", script.path],
            workingDirectory: Quickshell.env("HOME") + "/.local/bin"
        })
        root.visible = false
    }

    // ---------- Ventana ----------
    visible: false
    implicitWidth: 640
    implicitHeight: 480
    color: "transparent"

    // ---------- UI ----------
    Rectangle {
        anchors.fill: parent
        color: "transparent"

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(root.implicitWidth, 600)
            height: Math.min(root.implicitHeight * 0.8, 500)

            radius: Style.cornerRadius
            color: Style.surface("menu")
            border.color: Border.surfaceSpec("menu", root).color
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Style.spacing.medium
                spacing: Style.spacing.small

                TextField {
                    id: filterInput
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    placeholderText: qsTr("Search scripts...")
                    font: Style.font.menuFamily
                    color: root.barForeground
                    background: Rectangle {
                        radius: Style.cornerRadius
                        color: Style.color.surfaceBase
                        border.color: Style.color.borderMuted
                        border.width: 1
                    }
                    onTextChanged: {
                        root.applyFilter(text)
                    }
                    onAccepted: {
                        if (root.filteredScripts.length > 0) {
                            root.runScript(root.filteredScripts[0])
                        } else {
                            root.visible = false
                        }
                    }
                }

                ListView {
                    id: scriptList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.filteredScripts
                    currentIndex: -1

                    delegate: ScriptItem {
                        script: modelData
                        index: index
                        onActivated: root.runScript(script)
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }

                    focus: true
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            root.visible = false
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (scriptList.currentIndex >= 0 && scriptList.currentIndex < root.filteredScripts.length) {
                                root.runScript(root.filteredScripts[scriptList.currentIndex])
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Down) {
                            scriptList.currentIndex = Math.min(
                                scriptList.currentIndex + 1,
                                root.filteredScripts.length - 1
                            )
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            scriptList.currentIndex = Math.max(
                                scriptList.currentIndex - 1,
                                0
                            )
                            event.accepted = true
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24
                    Text {
                        anchors.centerIn: parent
                        text: root.filteredScripts.length + " script" + (root.filteredScripts.length !== 1 ? "s" : "") + " found"
                        font: Style.font.menuFamily
                        color: Style.color.textMuted
                    }
                }
            }
        }
    }

    Keys.onEscapePressed: root.visible = false
}
