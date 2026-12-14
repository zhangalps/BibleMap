import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root
    implicitHeight: contentCol.implicitHeight + 24
    radius: Theme.radiusMedium
    color: Theme.surface
    border.color: Theme.border
    border.width: 1

    property string routeName: ""
    property color routeColor: Theme.primary
    property var stops: []
    property int currentIndex: 0

    signal stopSelected(int index)
    signal inspectStopClicked(var stop)
    signal readRefClicked(string book, int chapter, int verse)
    signal exitRouteClicked()

    readonly property var currentStop: (stops && currentIndex >= 0 && currentIndex < stops.length)
        ? stops[currentIndex] : null

    ColumnLayout {
        id: contentCol
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        // Route title & progress
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                width: 10
                height: 10
                radius: 5
                color: root.routeColor
            }

            Text {
                text: root.routeName
                font.pixelSize: 13
                font.bold: true
                color: Theme.textSecondary
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: root.stops.length > 0 ? ((root.currentIndex + 1) + " / " + root.stops.length) : ""
                font.pixelSize: 12
                font.bold: true
                color: Theme.textPrimary
            }

            Rectangle {
                width: exitTxt.implicitWidth + 14
                height: 24
                radius: 12
                color: exitArea.containsMouse ? "#FEE2E2" : Theme.surfaceMuted

                Text {
                    id: exitTxt
                    anchors.centerIn: parent
                    text: "退出"
                    font.pixelSize: 12
                    color: Theme.danger
                }

                MouseArea {
                    id: exitArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.exitRouteClicked()
                }
            }
        }

        // Stop place + event title
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: root.currentStop !== null

            Rectangle {
                width: 26
                height: 26
                radius: 13
                color: root.routeColor

                Text {
                    anchors.centerIn: parent
                    text: root.currentStop ? (root.currentStop.routeOrder || (root.currentIndex + 1)) : ""
                    color: "white"
                    font.pixelSize: 12
                    font.bold: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: root.currentStop ? (root.currentStop.name_cn + " · " + (root.currentStop.eventTitle || "")) : ""
                    font.pixelSize: 14
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }

        // Event story summary
        Text {
            visible: root.currentStop !== null && (root.currentStop.eventSummary || "") !== ""
            Layout.fillWidth: true
            text: root.currentStop ? (root.currentStop.eventSummary || "") : ""
            font.pixelSize: 13
            lineHeight: 1.4
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        // Scripture jump + all refs chips
        RowLayout {
            visible: root.currentStop !== null
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                visible: root.currentStop && (root.currentStop.refLabel || "") !== ""
                width: refJumpTxt.implicitWidth + 16
                height: 26
                radius: 13
                color: refJumpArea.containsMouse ? Theme.primaryBorder : Theme.primaryLight
                border.color: Theme.primaryBorder
                border.width: 1

                Text {
                    id: refJumpTxt
                    anchors.centerIn: parent
                    text: root.currentStop ? ("📖 " + root.currentStop.refLabel + " ›") : ""
                    font.pixelSize: 12
                    color: Theme.primary
                }

                MouseArea {
                    id: refJumpArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.currentStop) {
                            root.readRefClicked(root.currentStop.refBook, root.currentStop.refChapter, root.currentStop.refVerse);
                        }
                    }
                }
            }

            Rectangle {
                width: allRefsTxt.implicitWidth + 14
                height: 26
                radius: 13
                color: allRefsArea.containsMouse ? Theme.surfaceHover : Theme.surfaceMuted
                border.color: Theme.border
                border.width: 1

                Text {
                    id: allRefsTxt
                    anchors.centerIn: parent
                    text: "地点全部经文"
                    font.pixelSize: 12
                    color: Theme.textSecondary
                }

                MouseArea {
                    id: allRefsArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.currentStop) {
                            root.inspectStopClicked(root.currentStop);
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Prev / Next stop buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                height: 32
                radius: Theme.radiusSmall
                color: root.currentIndex > 0 ? (prevArea.containsMouse ? Theme.surfaceHover : Theme.surfaceMuted) : Theme.surfaceMuted
                border.color: Theme.border
                border.width: 1
                opacity: root.currentIndex > 0 ? 1.0 : 0.45

                Text {
                    anchors.centerIn: parent
                    text: "← 上一站"
                    font.pixelSize: 13
                    color: Theme.textPrimary
                }

                MouseArea {
                    id: prevArea
                    anchors.fill: parent
                    enabled: root.currentIndex > 0
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.stopSelected(root.currentIndex - 1)
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 32
                radius: Theme.radiusSmall
                color: root.currentIndex < root.stops.length - 1 ? (nextArea.containsMouse ? "#1D4ED8" : Theme.primary) : Theme.surfaceMuted
                opacity: root.currentIndex < root.stops.length - 1 ? 1.0 : 0.45

                Text {
                    anchors.centerIn: parent
                    text: "下一站 →"
                    font.pixelSize: 13
                    color: root.currentIndex < root.stops.length - 1 ? "white" : Theme.textMuted
                }

                MouseArea {
                    id: nextArea
                    anchors.fill: parent
                    enabled: root.currentIndex < root.stops.length - 1
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.stopSelected(root.currentIndex + 1)
                }
            }
        }
    }
}
