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

    property bool opened: false
    property string filterText: ""
    property int selectedIndex: 0
    property bool cursorActive: false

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
    property int cardWidth: Math.min(Style.space(720), panel.width - Style.gapsOut * 2)
    property int cardHeight: Math.min(Style.space(560), panel.height - Style.gapsOut * 2)
    property int rowHeight: Math.max(Style.space(44), Style.font.body + Style.spacing.rowPaddingX * 2)

    property var matches: []

    function open(payloadJson) {
        root.opened = true
        root.filterText = ""
        root.selectedIndex = 0
        root.cursorActive = true
        root.matches = root.getAllScripts("")
        Qt.callLater(function() { keyCatcher.forceActiveFocus() })
    }

    function close() {
        root.opened = false
        root.filterText = ""
        root.selectedIndex = 0
    }

    function getAllScripts(query) {
        var out = []
        var q = (query || "").trim().toLowerCase()
        for (var i = 0; i < service.scriptModel.count; i++) {
            var e = service.scriptModel.get(i)
            if (!q || e.label.toLowerCase().includes(q) || e.description.toLowerCase().includes(q))
                out.push(e)
        }
        return out
    }

    function activateSelected() {
        if (root.selectedIndex < 0 || root.selectedIndex >= root.matches.length) return
        var item = root.matches[root.selectedIndex]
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
        target: root.service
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
            color: root.scrim
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        BorderSurface {
            id: card
            width: root.cardWidth
            height: root.cardHeight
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
                z: 0
                focus: true

                Keys.priority: Keys.BeforeItem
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

                Column {
                    anchors.fill: parent
                    anchors.topMargin: card.contentTopInset
                    anchors.rightMargin: card.contentRightInset
                    anchors.bottomMargin: card.contentBottomInset
                    anchors.leftMargin: card.contentLeftInset
                    spacing: root.contentSpacing

                    Rectangle {
                        width: parent.width
                        height: root.headerHeight
                        radius: root.cornerRadius
                        color: "transparent"

                        Text {
                            textFormat: Text.PlainText
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.filterText || "Search scripts..."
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
                            id: list
                            anchors.fill: parent
                            clip: true
                            model: root.matches
                            currentIndex: root.selectedIndex
                            spacing: Style.space(2)

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: list.width
                                height: root.rowHeight
                                radius: Style.space(4)
                                color: root.matches[index] && index === root.selectedIndex ? root.selectedBackground : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Style.space(8)
                                    anchors.rightMargin: Style.space(8)
                                    spacing: Style.space(12)

                                    Text {
                                        Layout.preferredWidth: Math.round(list.width * 0.6)
                                        text: modelData.label
                                        color: root.matches[index] && index === root.selectedIndex ? root.selectedText : root.foreground
                                        font.family: root.fontFamily
                                        font.pixelSize: Style.font.body
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.description
                                        color: root.foreground
                                        opacity: 0.55
                                        font.family: root.fontFamily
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
                        }
                    }
                }
            }
        }
    }
}
