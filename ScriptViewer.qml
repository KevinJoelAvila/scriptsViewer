import Quickshell

Overlay {
    id: root

    anchors: true
    layer {
        effect: "layer"
        opacity: 1.0
    }

    Rectangle {
        anchors.fill: parent
        color: "#1e1e2e"
        opacity: 0.95

        Label {
            anchors.centerIn: parent
            text: "Hola Mundo"
            font.pixelSize: 24
            color: "#cdd6f4"
        }
    }
}
