pragma Singleton
import QtQuick
import Quickshell

Item {
    id: service

    required property var shell

    property bool ready: false
    property string hotkey: "Super+F9"
    property string scriptsDir: Quickshell.env("HOME") + "/.local/bin"

    ListModel {
        id: scriptModel
    }

    signal invoke

    Process {
        id: scanner
        running: false
        command: ["sh", "-c",
            "for f in \"$HOME/.local/bin\"/*; do " +
            "[ -f \"$f\" ] && [ -x \"$f\" ] || continue; " +
            "n=$(grep -m1 -oP '^\\s*scName\\s*=\\s*\\K.*' \"$f\" 2>/dev/null); " +
            "d=$(grep -m1 -oP '^\\s*scDescription\\s*=\\s*\\K.*' \"$f\" 2>/dev/null); " +
            "printf '%s\\t%s\\t%s\\n' \"$(basename \"$f\")\" \"$n\" \"$d\"; done"]

        SplitParser {
            parent: scanner
            onRead: line => {
                const parts = line.split("\t")
                if (parts.length < 1 || !parts[0]) return
                scriptModel.append({
                    name: parts[0],
                    label: parts[1] && parts[1].length ? parts[1] : parts[0],
                    description: parts[2] || "",
                    path: service.scriptsDir + "/" + parts[0]
                })
            }
        }
        onExited: service.ready = true
    }

    Process {
        id: runner
        command: []
    }

    function rescan() {
        service.ready = false
        scriptModel.clear()
        scanner.running = true
    }

    function run(path) {
        if (!path || path.indexOf(service.scriptsDir + "/") !== 0) return
        runner.command = [path]
        runner.running = true
    }

    Component.onCompleted: {
        rescan()
        Quickshell.hotkey.bind(service.hotkey, () => {
            service.rescan()
            service.invoke()
        })
    }
}
