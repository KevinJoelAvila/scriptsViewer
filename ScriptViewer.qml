import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

PanelWindow {
  id: root

  // Inyectadas por omarchy-shell al cargar el plugin.
  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null

  // Ciclo de vida.
  property bool opened: false

  // Tokens del tema.
  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color scrim: Commons.Color.menu.scrim
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding

  // Propiedades de la ventana.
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
  }

  function close() {
    console.log("ScriptViewer: close() called")
    root.opened = false
  }

  function dismiss() {
    root.opened = false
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
    width: Style.space(560)
    height: Style.space(320)
    radius: root.cornerRadius
    anchors.centerIn: parent
    color: root.background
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

      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          root.dismiss()
          event.accepted = true
        }
      }
    }

    Column {
      anchors.centerIn: parent
      spacing: Style.space(12)

      Text {
        text: "Script Viewer"
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.title
        horizontalAlignment: Text.AlignHCenter
      }

      Text {
        text: "Overlay abierto correctamente"
        color: root.foreground
        opacity: 0.7
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        horizontalAlignment: Text.AlignHCenter
      }

      Text {
        text: "Pulsa Escape o haz clic fuera para cerrar"
        color: root.foreground
        opacity: 0.5
        font.family: root.fontFamily
        font.pixelSize: Style.font.small
        horizontalAlignment: Text.AlignHCenter
      }
    }
  }
}
