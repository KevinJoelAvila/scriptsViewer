import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  // Injected by omarchy-shell when this plugin is loaded.
  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null

  // Overlay lifecycle state.
  property bool opened: false
  property string filterText: ""
  property int selectedIndex: 0
  property bool cursorActive: false

  // Data.
  property var allScripts: []
  property var filteredScripts: []
  property bool scriptsLoaded: false
  property bool pendingReload: false

  // Paths.
  readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
  readonly property string pluginDir: configDir + "/omarchy/plugins/" + (root.manifest && root.manifest.id ? root.manifest.id : "io.github.kevinjoelavila.script-viewer")
  readonly property string scanScriptPath: pluginDir + "/scan.sh"
  readonly property string scriptsDir: Quickshell.env("HOME") + "/.local/bin"

  // Theme tokens (same menu surface as the built-in Super+K menu).
  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding
  property int headerHeight: Math.max(Style.space(34), Style.font.title + Style.spacing.controlPaddingY * 2)
  property int contentSpacing: Style.spacing.md
  property int cardWidth: Math.min(Style.space(640), panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(Style.space(600), panel.height - Style.gapsOut * 2)
  property int rowHeight: Math.max(Style.space(46), Style.font.body + Style.spacing.rowPaddingX * 2)

  function open(payloadJson) {
    var payload = ({})
    try { payload = JSON.parse(payloadJson || "{}") } catch (e) { payload = ({}) }
    root.opened = true
    root.filterText = ""
    root.selectedIndex = 0
    root.cursorActive = true
    root.reloadScripts()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function") {
      root.shell.hide((root.manifest && root.manifest.id) || "io.github.kevinjoelavila.script-viewer")
    }
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open("{}")
  }

  function reloadScripts() {
    root.allScripts = []
    root.filteredScripts = []
    root.scriptsLoaded = false
    root.selectedIndex = 0
    root.disarmPointer()
    if (loaderProc.running) {
      root.pendingReload = true
      loaderProc.running = false
    } else {
      root.pendingReload = false
      loaderProc.running = true
    }
  }

  function parseScriptLine(line) {
    if (!line || line.length === 0) return null
    line = line.replace(/\r$/, "")
    var t1 = line.indexOf("\t")
    if (t1 < 0) return null
    var t2 = line.indexOf("\t", t1 + 1)
    if (t2 < 0) return null
    return {
      fileName: line.slice(0, t1),
      scName: line.slice(t1 + 1, t2),
      description: line.slice(t2 + 1)
    }
  }

  function addScript(rawLine) {
    var script = root.parseScriptLine(rawLine)
    if (!script) return
    script.scName = String(script.scName || "").trim()
    script.description = String(script.description || "").trim()
    if (script.scName.length === 0) script.scName = script.fileName
    root.allScripts = root.allScripts.concat([script])
  }

  function finishLoading() {
    root.scriptsLoaded = true
    root.rebuildDisplay()
  }

  function rebuildDisplay() {
    root.disarmPointer()
    var query = root.filterText.trim().toLowerCase()
    var out = []
    for (var i = 0; i < root.allScripts.length; i++) {
      var s = root.allScripts[i]
      if (query.length === 0 ||
          s.scName.toLowerCase().indexOf(query) !== -1 ||
          s.description.toLowerCase().indexOf(query) !== -1 ||
          s.fileName.toLowerCase().indexOf(query) !== -1) {
        out.push(s)
      }
    }
    root.filteredScripts = out
    if (out.length === 0) {
      root.selectedIndex = 0
    } else if (root.selectedIndex >= out.length) {
      root.selectedIndex = out.length - 1
    } else if (root.selectedIndex < 0) {
      root.selectedIndex = 0
    }
    if (out.length > 0) {
      Qt.callLater(function() {
        resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
      })
    }
  }

  function select(delta) {
    var count = root.filteredScripts.length
    if (count === 0) return root.disarmPointer()
    if (!root.cursorActive) {
      root.cursorActive = true
      root.selectedIndex = delta < 0 ? count - 1 : 0
    } else {
      root.selectedIndex = (root.selectedIndex + delta + count) % count
    }
    resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
  }

  function selectAbsolute(index) {
    var count = root.filteredScripts.length
    if (count === 0) return root.disarmPointer()
    root.cursorActive = true
    root.selectedIndex = Math.max(0, Math.min(index, count - 1))
    resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
  }

  function setFilter(nextFilter) {
    root.filterText = nextFilter
    root.selectedIndex = 0
    root.cursorActive = true
    root.rebuildDisplay()
  }

  function activateIndex(index) {
    if (index < 0 || index >= root.filteredScripts.length) return
    var script = root.filteredScripts[index]
    if (!script) return
    var path = root.scriptsDir + "/" + script.fileName
    root.dismiss()
    Quickshell.execDetached([path])
  }

  function disarmPointer() {
    pointerGate.reset()
  }

  Process {
    id: loaderProc
    command: ["bash", root.scanScriptPath]
    onStarted: {
      root.allScripts = []
      root.filteredScripts = []
      root.scriptsLoaded = false
    }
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
      root.finishLoading()
    }
  }

  PointerMoveGate {
    id: pointerGate
    referenceItem: card
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "omarchy-script-viewer"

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
      shadowSection: "menu"
      width: root.cardWidth
      height: root.cardHeight
      radius: root.cornerRadius
      anchors.centerIn: parent
      color: root.background
      fillGradient: Commons.Color.menu.backgroundGradient
      texture: Border.texture("menu")
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea {
        anchors.fill: parent
        onClicked: {}
      }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            if (root.filterText) root.setFilter("")
            else root.dismiss()
            event.accepted = true
          } else if (Util.editsFilter(event, root.filterText)) {
            root.setFilter(Util.editedFilter(event, root.filterText))
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            root.select(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            root.select(1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageUp) {
            root.select(-6)
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown) {
            root.select(6)
            event.accepted = true
          } else if (event.key === Qt.Key_Home) {
            root.selectAbsolute(0)
            event.accepted = true
          } else if (event.key === Qt.Key_End) {
            root.selectAbsolute(root.filteredScripts.length - 1)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.cursorActive) root.activateIndex(root.selectedIndex)
            else if (root.filteredScripts.length > 0) root.cursorActive = true
            event.accepted = true
          } else if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
            root.setFilter(root.filterText + event.text)
            event.accepted = true
          }
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: root.contentSpacing

        CornerRectangle {
          width: parent.width
          height: root.headerHeight
          radius: root.cornerRadius
          color: "transparent"

          Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.filterText || "Buscar scripts…"
            color: root.foreground
            opacity: root.filterText ? 1 : 0.58
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            elide: Text.ElideRight
          }
        }

        Item {
          width: parent.width
          height: parent.height - root.headerHeight - root.contentSpacing

          ListView {
            id: resultList
            anchors.fill: parent
            model: root.filteredScripts
            clip: true
            spacing: Style.space(4)
            boundsBehavior: Flickable.StopAtBounds

            WheelHandler {
              acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
              target: null
              onWheel: function(event) {
                Util.wheelScroll(resultList, event, root.rowHeight * 3)
              }
            }

            delegate: CornerRectangle {
              id: row
              required property int index
              required property var modelData
              readonly property bool hasCursor: root.cursorActive && index === root.selectedIndex
              width: ListView.view.width
              height: root.rowHeight
              radius: root.cornerRadius
              color: hasCursor ? root.selectedBackground : "transparent"
              fillGradient: hasCursor ? Commons.Color.menu.selectedBackgroundGradient : null

              Row {
                anchors.fill: parent
                anchors.leftMargin: Style.space(12)
                anchors.rightMargin: Style.space(12)
                spacing: Style.spacing.sm

                Text {
                  id: nameText
                  anchors.verticalCenter: parent.verticalCenter
                  width: Math.min(parent.width * 0.45, Style.space(260))
                  textFormat: Text.PlainText
                  text: row.modelData.scName
                  color: row.hasCursor ? root.selectedText : root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.title
                  elide: Text.ElideRight
                  wrapMode: Text.NoWrap
                  verticalAlignment: Text.AlignVCenter
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - nameText.width - parent.spacing
                  textFormat: Text.PlainText
                  text: row.modelData.description
                  color: row.hasCursor ? root.selectedText : root.foreground
                  opacity: row.hasCursor ? 1.0 : 0.65
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                  elide: Text.ElideRight
                  wrapMode: Text.NoWrap
                  horizontalAlignment: Text.AlignRight
                  verticalAlignment: Text.AlignVCenter
                }
              }

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: function(mouse) {
                  if (!pointerGate.moved(rowMouse, mouse)) return
                  root.cursorActive = true
                  root.selectedIndex = index
                }
                onClicked: {
                  root.cursorActive = true
                  root.selectedIndex = index
                  root.activateIndex(index)
                }
              }
            }
          }

          Column {
            anchors.centerIn: parent
            width: parent.width - 2 * root.contentMargin
            spacing: Style.space(8)
            visible: root.scriptsLoaded && root.filteredScripts.length === 0

            Text {
              text: ""
              color: root.selectedText
              opacity: 0.8
              font.family: root.fontFamily
              font.pixelSize: Style.font.displayLarge
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }

            Text {
              textFormat: Text.PlainText
              text: root.filterText ? "No hay scripts que coincidan" : "No se encontraron scripts en ~/.local/bin"
              color: root.foreground
              opacity: 0.7
              font.family: root.fontFamily
              font.pixelSize: Style.font.title
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
              elide: Text.ElideRight
            }
          }
        }
      }
    }
  }
}
