import QtQuick
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: root
    spacing: 12

    property bool isClusterMode: false
    property bool cameFromCluster: false
    property string titleText: ""
    property string clusterTitle: ""
    property int currentPlaceId: -1
    property double clusterLat: 0
    property double clusterLon: 0
    property bool showCloseButton: true

    signal backToCluster()
    signal closeRequested()
    signal zoomToCluster(double lat, double lon)
    signal subPlaceSelected(int placeId, string placeName)
    signal verseSelected(string book, int chapter, int verse)

    function showCluster(subPlaces, title, lat, lon) {
        isClusterMode = true;
        cameFromCluster = true;
        clusterTitle = title;
        titleText = title;
        clusterLat = lat;
        clusterLon = lon;
        clusterModel.clear();
        for (var i = 0; i < subPlaces.length; i++) {
            clusterModel.append(subPlaces[i]);
        }
    }

    function showPlace(placeId, placeName, fromCluster) {
        isClusterMode = false;
        cameFromCluster = (fromCluster === true);
        currentPlaceId = placeId;
        titleText = placeName;
        var refs = dbManager.getPlaceRefs(placeId);
        refModel.clear();
        for (var i = 0; i < refs.length; i++) {
            refModel.append(refs[i]);
        }
    }

    ListModel { id: refModel }
    ListModel { id: clusterModel }

    // Header
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            visible: !root.isClusterMode && root.cameFromCluster
            width: 34
            height: 34
            radius: 17
            color: backArea.containsMouse ? Theme.surfaceHover : Theme.surfaceMuted

            Image {
                anchors.centerIn: parent
                width: 18
                height: 18
                sourceSize: Qt.size(18, 18)
                source: "qrc:/resource/back.svg"
            }

            MouseArea {
                id: backArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.isClusterMode = true;
                    root.titleText = root.clusterTitle;
                    root.backToCluster();
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: root.titleText
                font.pixelSize: 18
                font.bold: true
                color: Theme.textPrimary
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: root.isClusterMode
                    ? ("该区域包含 " + clusterModel.count + " 个圣经地点")
                    : ("相关经文共 " + refModel.count + " 处")
                font.pixelSize: 12
                color: Theme.textSecondary
            }
        }

        Rectangle {
            visible: root.isClusterMode
            width: zoomText.implicitWidth + 16
            height: 30
            radius: 15
            color: Theme.primaryLight
            border.color: Theme.primaryBorder
            border.width: 1

            Text {
                id: zoomText
                anchors.centerIn: parent
                text: "放大查看"
                font.pixelSize: 12
                color: Theme.primary
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.zoomToCluster(root.clusterLat, root.clusterLon)
            }
        }

        Rectangle {
            visible: root.showCloseButton
            width: 32
            height: 32
            radius: 16
            color: closeArea.containsMouse ? Theme.surfaceHover : Theme.surfaceMuted

            Image {
                anchors.centerIn: parent
                width: 14
                height: 14
                sourceSize: Qt.size(14, 14)
                source: "qrc:/resource/cancel.svg"
            }

            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.closeRequested()
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Theme.border
    }

    // Empty state for place with 0 refs
    Item {
        visible: !root.isClusterMode && refModel.count === 0
        Layout.fillWidth: true
        Layout.fillHeight: true

        Text {
            anchors.centerIn: parent
            text: "暂无关联经文记录"
            font.pixelSize: 14
            color: Theme.textMuted
        }
    }

    // Place references list
    ListView {
        visible: !root.isClusterMode && refModel.count > 0
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 10
        model: refModel

        delegate: Rectangle {
            width: ListView.view.width
            height: refCol.implicitHeight + 22
            radius: Theme.radiusMedium
            color: refArea.containsMouse ? Theme.surfaceMuted : Theme.surface
            border.color: refArea.containsMouse ? Theme.primaryBorder : Theme.border
            border.width: 1

            ColumnLayout {
                id: refCol
                anchors.fill: parent
                anchors.margins: 11
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    Rectangle {
                        color: Theme.primaryLight
                        radius: 6
                        width: refTag.implicitWidth + 14
                        height: refTag.implicitHeight + 6

                        Text {
                            id: refTag
                            anchors.centerIn: parent
                            text: (model.book_cn || dbManager.getBookName(model.book)) + " " + model.chapter + ":" + model.verse
                            font.pixelSize: 12
                            font.bold: true
                            color: Theme.primary
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "阅读全文 ›"
                        font.pixelSize: 12
                        color: Theme.primary
                    }
                }

                Text {
                    text: model.content && model.content !== "" ? model.content : "点击跳转阅读此节经文..."
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    font.pixelSize: 14
                    lineHeight: 1.45
                    color: Theme.textSecondary
                }
            }

            MouseArea {
                id: refArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.verseSelected(model.book, model.chapter, model.verse)
            }
        }
    }

    // Cluster sub-places list
    ListView {
        visible: root.isClusterMode
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 8
        model: clusterModel

        delegate: Rectangle {
            width: ListView.view.width
            height: 52
            radius: Theme.radiusSmall
            color: subArea.containsMouse ? Theme.primaryLight : Theme.surface
            border.color: Theme.border
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                Rectangle {
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.accent
                }

                Text {
                    text: model.name_cn
                    font.pixelSize: 15
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    text: (model.refCount || 0) > 0 ? ((model.refCount || 0) + " 处 ›") : "查看 ›"
                    font.pixelSize: 12
                    color: Theme.primary
                }
            }

            MouseArea {
                id: subArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.subPlaceSelected(model.id, model.name_cn)
            }
        }
    }
}
