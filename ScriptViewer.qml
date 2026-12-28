import Quickshell
import Quickshell.Io
import QtQuick
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  // Injected by omarchy-shell when the plugin is loaded.
  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null

  // Lifecycle state.
  property bool opened: false

  // Theme tokens (misma sección [menu] que usa el menú de Super + K).
  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color scrim: Commons.Color.menu.scrim
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding
  property int cardWidth: Math.min(Style.space(560), panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(Style.space(320), panel.height - Style.gapsOut * 2)

  function open(payloadJson) {
    root.opened = true
  }

  function close() {
    root.opened = false
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open("{}")
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "omarchy-script-viewer"

    // Fondo oscuro translúcido, igual que el scrim del menú.
    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    // Clic fuera de la tarjeta = cerrar.
    MouseArea {
      anchors.fill: parent
      onClicked: root.close()
    }

    // Tarjeta centrada con la misma superficie que el menú de Super + K.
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

      // Evita que el clic dentro de la tarjeta se propague al MouseArea de fuera.
      MouseArea {
        anchors.fill: parent
        onClicked: {}
      }

      // Captura de teclado para Escape.
      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            root.close()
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
}
