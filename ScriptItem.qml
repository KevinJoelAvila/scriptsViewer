import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.Commons as Commons

Rectangle {
    id: root
    property var script

    height: 56
    width: parent ? parent.width : 500
    radius: Style.cornerRadius
    color: scriptList && scriptList.currentIndex === index ? Style.color.surfaceVariant : "transparent"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.spacing.medium
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: script.name
            font: Style.font.menuFamily
            color: root.barForeground
            elide: Text.ElideRight
            fontSizeMode: Text.SingleLine
            font.pixelSize: 14
        }

        Text {
            Layout.fillWidth: true
            text: script.description
            font: Style.font.menuFamily
            color: Style.color.textMuted
            elide: Text.ElideRight
            fontSizeMode: Text.SingleLine
            font.pixelSize: 12
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            scriptList.currentIndex = index
            activated()
        }
        onEntered: {
            color = Style.color.surfaceVariant + "60"
        }
        onExited: {
            color = scriptList.currentIndex === index ? Style.color.surfaceVariant : "transparent"
        }
    }
}
