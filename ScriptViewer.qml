import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

PanelWindow {
  id: root

  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null
  property bool opened: false

  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color scrim: Commons.Color.menu.scrim
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding

  property var scripts: []
  property int selectedIndex: 0
  property bool loaded: false
  property bool pendingReload: false

  readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
  readonly property string pluginDir: configDir + "/omarchy/plugins/" + (root.manifest && root.manifest.id ? root.manifest.id : "io.github.kevinjoelavila.script-viewer")
  readonly property string scanScriptPath: pluginDir + "/scan.sh"
  readonly property string scriptsDir: Quickshell.env("HOME") + "/.local/bin"

  visible: root.opened
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  WlrLayershell.namespace: "omarchy-script-viewer"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  function open(payloadJson) {
    console.log("ScriptViewer: open() called")
    root.opened = true
    root.selectedIndex = 0
    root.reload()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    console.log("ScriptViewer: close() called")
    root.opened = false
  }

  function dismiss() {
    root.opened = false
  }

  function reload() {
    root.scripts = []
    root.loaded = false
    root.selectedIndex = 0
    if (loaderProc.running) {
      loaderProc.running = false
      root.pendingReload = true
    } else {
      loaderProc.running = true
    }
  }

  function addScript(line) {
    if (!line || line.length === 0) return
    const t1 = line.indexOf("\t")
    if (t1 < 0) return
    const t2 = line.indexOf("\t", t1 + 1)
    if (t2 < 0) return
    const fileName = line.slice(0, t1)
    let scName = line.slice(t1 + 1, t2).trim()
    const desc = line.slice(t2 + 1).trim()
    if (scName.length === 0) scName = fileName
    const next = root.scripts.slice()
    next.push({ fileName: fileName, scName: scName, description: desc })
    root.scripts = next
  }

  function finishLoad() {
    root.loaded = true
    if (root.selectedIndex >= root.scripts.length) {
      root.selectedIndex = Math.max(0, root.scripts.length - 1)
    }
  }

  function moveSelection(delta) {
    const count = root.scripts.length
    if (count === 0) return
    root.selectedIndex = (root.selectedIndex + delta + count) % count
    list.positionViewAtIndex(root.selectedIndex, ListView.Contain)
  }

  function activateIndex(index) {
    if (index < 0 || index >= root.scripts.length) return
    const script = root.scripts[index]
    if (!script) return
    const path = root.scriptsDir + "/" + script.fileName
    console.log("ScriptViewer: executing " + path)
    root.dismiss()
    Quickshell.execDetached([path])
  }

  Process {
    id: loaderProc
    command: ["bash", root.scanScriptPath]
    stdout: SplitParser {
      onRead: function(data) {
        root.addScript(data)
      }
    }
    onExited: function(exitCode) {
      if (root.pendingReload) {
        root.pendingReload = false
        loaderProc.running = true
        return
      }
      root.finishLoad()
    }
  }

  Rectangle {
    anchors.fill: parent
    color: root.scrim
  }

  MouseArea {
    anchors.fill: parent
    onClicked: root.dismiss()
  }

  BorderSurface {
    id: card
    width: Style.space(640)
    height: Style.space(560)
    radius: root.cornerRadius
    anchors.centerIn: parent
    color: root.background
    borderSpec: root.borderSpec

    MouseArea {
      anchors.fill: parent
      onClicked: {}
    }

    Item {
      id: keyCatcher
      anchors.fill: parent
      focus: true

      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          root.dismiss()
          event.accepted = true
        } else if (event.key === Qt.Key_Up) {
          root.moveSelection(-1)
          event.accepted = true
        } else if (event.key === Qt.Key_Down) {
          root.moveSelection(1)
          event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          root.activateIndex(root.selectedIndex)
          event.accepted = true
        }
      }
    }

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: root.contentMargin
      spacing: Style.space(12)

      Text {
        Layout.fillWidth: true
        text: "Script Viewer"
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.title
        horizontalAlignment: Text.AlignHCenter
      }

      ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        model: root.scripts
        clip: true
        spacing: Style.space(4)

        delegate: Rectangle {
          id: row
          required property int index
          required property var modelData
          readonly property bool isSelected: index === root.selectedIndex
          width: list.width
          height: Style.space(48)
          radius: Style.space(4)
          color: isSelected ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

          Row {
            anchors.fill: parent
            anchors.leftMargin: Style.space(12)
            anchors.rightMargin: Style.space(12)
            spacing: Style.space(12)

            Text {
              id: nameText
              anchors.verticalCenter: parent.verticalCenter
              width: Math.min(parent.width * 0.4, Style.space(220))
              text: row.modelData.scName
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              elide: Text.ElideRight
              verticalAlignment: Text.AlignVCenter
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - nameText.width - parent.spacing
              text: row.modelData.description
              color: root.foreground
              opacity: 0.7
              font.family: root.fontFamily
              font.pixelSize: Style.font.small
              elide: Text.ElideRight
              horizontalAlignment: Text.AlignRight
              verticalAlignment: Text.AlignVCenter
            }
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: root.selectedIndex = row.index
            onClicked: root.activateIndex(row.index)
          }
        }
      }

      Text {
        Layout.fillWidth: true
        visible: root.loaded && root.scripts.length === 0
        text: "No se encontraron scripts en ~/.local/bin"
        color: root.foreground
        opacity: 0.6
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        horizontalAlignment: Text.AlignHCenter
      }
    }
  }
}
