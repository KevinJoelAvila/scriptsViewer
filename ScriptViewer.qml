import Quickshell

PanelWindow {
    id: root

    anchors {
        allEdges: true
    }

    layer.effect: "layer"

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: root.close()
    }

    Rectangle {
        anchors.fill: parent
        color: "#1e1e2e"
        opacity: 0.95

        Text {
            id: greeting
            anchors.centerIn: parent
            text: "Hola Mundo"
            color: "#cdd6f4"
            font.pixelSize: 24
        }
    }
}
