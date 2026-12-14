import QtQuick
import QtQuick.Layouts
import "../theme"

Column {
    id: root
    spacing: 8

    signal zoomInClicked()
    signal zoomOutClicked()
    signal resetCenterClicked()

    Rectangle {
        width: 40
        height: 81
        radius: Theme.radiusSmall
        color: Theme.surface
        border.color: Theme.border
        border.width: 1

        Column {
            anchors.fill: parent

            Item {
                width: 40
                height: 40
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 6
                    color: zoomInArea.pressed ? Theme.border : (zoomInArea.containsMouse ? Theme.surfaceHover : "transparent")
                }
                Text {
                    anchors.centerIn: parent
                    text: "+"
                    font.pixelSize: 20
                    font.bold: true
                    color: Theme.textPrimary
                }
                MouseArea {
                    id: zoomInArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.zoomInClicked()
                }
            }

            Rectangle {
                width: parent.width - 12
                height: 1
                anchors.horizontalCenter: parent.horizontalCenter
                color: Theme.border
            }

            Item {
                width: 40
                height: 40
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 6
                    color: zoomOutArea.pressed ? Theme.border : (zoomOutArea.containsMouse ? Theme.surfaceHover : "transparent")
                }
                Text {
                    anchors.centerIn: parent
                    text: "−"
                    font.pixelSize: 20
                    font.bold: true
                    color: Theme.textPrimary
                }
                MouseArea {
                    id: zoomOutArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.zoomOutClicked()
                }
            }
        }
    }

    Rectangle {
        width: 40
        height: 40
        radius: Theme.radiusSmall
        color: resetArea.pressed ? Theme.border : (resetArea.containsMouse ? Theme.surfaceHover : Theme.surface)
        border.color: Theme.border
        border.width: 1

        Text {
            anchors.centerIn: parent
            text: "⌖"
            font.pixelSize: 20
            color: Theme.primary
        }

        MouseArea {
            id: resetArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.resetCenterClicked()
        }
    }
}
