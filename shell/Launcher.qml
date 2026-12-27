pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
    id: root
    required property var service
    required property var shell

    property var matches: []
    property bool opened: false
    property string filterText: ""
    property int selectedIndex: 0

    property color menuBackground: Commons.Color.menu.background
    property color menuForeground: Commons.Color.menu.text
    property color menuBorder: Commons.Color.menu.border
    property color menuSelectedBackground: Commons.Color.menu.selectedBackground
    property color menuSelectedText: Commons.Color.menu.selectedText
    property string menuFontFamily: Style.font.menuFamily

    function open(payloadJson) {
        var payload = ({})
        try { payload = JSON.parse(payloadJson || "{}") } catch (e) { payload = ({}) }

        root.filterText = ""
        root.selectedIndex = 0
        root.matches = root.getAllScripts("")
        root.opened = true
        root.refresh()

        Qt.callLater(function() { filterInput.forceActiveFocus() })
    }

    function close() {
        root.opened = false
        root.filterText = ""
        root.selectedIndex = 0
    }

    function getAllScripts(query) {
        const out = []
        const q = (query || "").trim().toLowerCase()
        for (let i = 0; i < service.scriptModel.count; i++) {
            const e = service.scriptModel.get(i)
            if (!q || e.label.toLowerCase().includes(q) || e.description.toLowerCase().includes(q))
                out.push(e)
        }
        return out
    }

    function refresh() {
        root.matches = root.getAllScripts(root.filterText)
        if (root.matches.length > 0 && root.selectedIndex >= root.matches.length)
            root.selectedIndex = root.matches.length - 1
        else if (root.selectedIndex < 0)
            root.selectedIndex = 0
    }

    function activateSelected() {
        if (root.selectedIndex < 0 || root.selectedIndex >= root.matches.length) return
        const item = root.matches[root.selectedIndex]
        service.run(item.path)
        root.close()
    }

    function select(delta) {
        if (root.matches.length === 0) return
        var from = root.selectedIndex + delta
        if (from < 0) from = root.matches.length - 1
        if (from >= root.matches.length) from = 0
        root.selectedIndex = from
    }

    Connections {
        target: service
        function onInvoke() {
            root.open("{}")
        }
    }

    OverlayWindow {
        id: panel
        shown: root.opened

        WlrLayershell.namespace: "omarchy-script-viewer"

        Rectangle {
            anchors.fill: parent
            color: root.menuBackground
            border.color: root.menuBorder
            border.width: 1
            radius: Style.cornerRadius

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Style.space(8)
                spacing: Style.space(8)

                FilterInput {
                    id: filterInput
                    Layout.fillWidth: true
                    placeholderText: "Search scripts..."
                    color: root.menuForeground
                    font.family: root.menuFontFamily
                    font.pixelSize: Style.font.heading
                    onTextChanged: {
                        root.filterText = text
                        root.refresh()
                    }
                    keyHandler: keyCatcher
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: ListModel {
                        id: matchesModel
                        Component.onCompleted: {
                            for (let i = 0; i < root.matches.length; i++) {
                                append({
                                    label: root.matches[i].label,
                                    description: root.matches[i].description,
                                    path: root.matches[i].path
                                })
                            }
                        }
                    }
                    currentIndex: root.selectedIndex
                    spacing: Style.space(2)

                    delegate: Rectangle {
                        required property int index
                        width: list.width
                        height: Style.space(44)
                        radius: Style.space(4)
                        color: root.matches[index] && index === root.selectedIndex ? root.menuSelectedBackground : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Style.space(8)
                            anchors.rightMargin: Style.space(8)
                            spacing: Style.space(12)

                            Text {
                                Layout.preferredWidth: Math.round(list.width * 0.6)
                                text: modelData.label
                                color: root.matches[index] && index === root.selectedIndex ? root.menuSelectedText : root.menuForeground
                                font.family: root.menuFontFamily
                                font.pixelSize: Style.font.body
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.description
                                color: root.menuForeground
                                opacity: 0.55
                                font.family: root.menuFontFamily
                                font.pixelSize: Style.font.caption
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignRight
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.selectedIndex = index
                                root.activateSelected()
                            }
                            onEntered: root.selectedIndex = index
                        }
                    }

                    keyNavigationEnabled: true
                }
            }
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        z: 1

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                root.close()
                event.accepted = true
            } else if (event.key === Qt.Key_Down || Util.readingKey(event) === Qt.Key_Right) {
                root.select(1)
                event.accepted = true
            } else if (event.key === Qt.Key_Up || Util.readingKey(event) === Qt.Key_Left) {
                root.select(-1)
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.activateSelected()
                event.accepted = true
            }
        }
    }
}
