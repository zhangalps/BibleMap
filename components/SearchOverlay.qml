import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: root
    spacing: 6

    property alias text: searchField.text
    property var suggestions: []
    property bool showDropdown: false

    signal placeSelected(var place)
    signal cleared()

    function clearSearch() {
        searchField.text = "";
        searchField.focus = false;
        suggestions = [];
        showDropdown = false;
        root.cleared();
    }

    Rectangle {
        Layout.fillWidth: true
        height: 44
        radius: Theme.radiusMedium
        color: Theme.surface
        border.color: searchField.activeFocus ? Theme.primary : Theme.border
        border.width: searchField.activeFocus ? 1.5 : 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 8
            spacing: 8

            Image {
                source: "qrc:/resource/search.svg"
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                sourceSize: Qt.size(18, 18)
                opacity: searchField.activeFocus ? 0.9 : 0.55
            }

            TextField {
                id: searchField
                Layout.fillWidth: true
                Layout.fillHeight: true
                placeholderText: "搜索圣经地点（如：耶路撒冷）"
                placeholderTextColor: Theme.textMuted
                color: Theme.textPrimary
                font.pixelSize: 14
                verticalAlignment: TextInput.AlignVCenter
                background: Item {}

                onTextChanged: {
                    var kw = text.trim();
                    if (kw.length > 0) {
                        root.suggestions = dbManager.searchPlaces(kw);
                        root.showDropdown = true;
                    } else {
                        root.suggestions = [];
                        root.showDropdown = false;
                        root.cleared();
                    }
                }

                onAccepted: {
                    if (root.suggestions.length > 0) {
                        var first = root.suggestions[0];
                        root.showDropdown = false;
                        searchField.focus = false;
                        root.placeSelected(first);
                    }
                }
            }

            Rectangle {
                visible: searchField.text.length > 0
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 14
                color: clearArea.containsMouse ? Theme.surfaceHover : "transparent"

                Image {
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    sourceSize: Qt.size(14, 14)
                    source: "qrc:/resource/cancel.svg"
                }

                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.clearSearch()
                }
            }
        }
    }

    // Live search candidate dropdown
    Rectangle {
        visible: root.showDropdown && searchField.text.trim().length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: root.suggestions.length > 0
            ? Math.min(root.suggestions.length * 46 + 8, 240)
            : 52
        radius: Theme.radiusMedium
        color: Theme.surface
        border.color: Theme.border
        border.width: 1
        clip: true

        Text {
            visible: root.suggestions.length === 0
            anchors.centerIn: parent
            text: "未找到匹配的圣经地点"
            color: Theme.textMuted
            font.pixelSize: 13
        }

        ListView {
            visible: root.suggestions.length > 0
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            model: root.suggestions

            delegate: Rectangle {
                width: ListView.view.width
                height: 44
                radius: Theme.radiusSmall
                color: itemArea.containsMouse ? Theme.primaryLight : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        text: modelData.name_cn
                        font.pixelSize: 14
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: (modelData.refCount || 0) > 0
                        width: refBadgeText.implicitWidth + 12
                        height: 22
                        radius: 11
                        color: Theme.surfaceMuted
                        border.color: Theme.border
                        border.width: 1

                        Text {
                            id: refBadgeText
                            anchors.centerIn: parent
                            text: (modelData.refCount || 0) + " 处经文"
                            font.pixelSize: 11
                            color: Theme.textSecondary
                        }
                    }
                }

                MouseArea {
                    id: itemArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.showDropdown = false;
                        searchField.focus = false;
                        root.placeSelected(modelData);
                    }
                }
            }
        }
    }
}
