import QtQuick
import QtQuick.Layouts
import qs.Commons

Rectangle {
    id: root

    required property var script
    property int index
    signal activated()

    height: 56
    width: parent ? parent.width : 500
    radius: Style.cornerRadius

    color: {
        if (scriptList && scriptList.currentIndex === index) {
            return Style.color.surfaceVariant
        }
        return "transparent"
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.spacing.medium
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: root.script.name
            font: Style.font.menuFamily
            color: root.barForeground
            elide: Text.ElideRight
            maximumLineCount: 1
            font.pixelSize: 14
        }

        Text {
            Layout.fillWidth: true
            text: root.script.description
            font: Style.font.menuFamily
            color: Style.color.textMuted
            elide: Text.ElideRight
            maximumLineCount: 1
            font.pixelSize: 12
        }
    }

    property color barForeground: Style.color.text

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            scriptList.currentIndex = root.index
            root.activated()
        }
        onEntered: {
            root.color = Style.color.surfaceVariant + "60"
        }
        onExited: {
            if (scriptList && scriptList.currentIndex === root.index) {
                root.color = Style.color.surfaceVariant
            } else {
                root.color = "transparent"
            }
        }
    }
}
