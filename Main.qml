import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import "theme"
import "views"

ApplicationWindow {
    id: window
    visible: true
    width: 960
    height: 680
    minimumWidth: 360
    minimumHeight: 540
    title: "Bible Map - 圣经地图"
    color: Theme.surface

    readonly property bool isWide: width >= Theme.wideBreakpoint
    property int currentTabIndex: 0

    function openBibleAt(book, chapter, verse) {
        currentTabIndex = 1;
        if (biblePageLoader.item) {
            biblePageLoader.item.forceLoadVerses(book, chapter, verse, true);
        }
    }

    function handleBackNavigation() {
        if (currentTabIndex === 0 && mapPage.hasOpenOverlay()) {
            mapPage.closeTopOverlay();
            return true;
        }
        if (currentTabIndex === 1 && biblePageLoader.item) {
            if (biblePageLoader.item.hasOpenOverlay()) {
                biblePageLoader.item.closeTopOverlay();
                return true;
            }
            if (biblePageLoader.item.cameFromMap) {
                currentTabIndex = 0;
                return true;
            }
        }
        return false;
    }

    Shortcut {
        sequences: [StandardKey.Back]
        onActivated: window.handleBackNavigation()
    }

    onClosing: function(close) {
        if (window.handleBackNavigation()) {
            close.accepted = false;
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Desktop Left Navigation Rail
        Rectangle {
            visible: window.isWide
            Layout.preferredWidth: Theme.navRailWidth
            Layout.fillHeight: true
            color: Theme.surface

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.border
                anchors.right: parent.right
            }

            ColumnLayout {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 16
                spacing: 12

                Repeater {
                    model: [
                        { label: "地图", icon: "qrc:/resource/map.svg", iconSel: "qrc:/resource/map_selected.svg" },
                        { label: "圣经", icon: "qrc:/resource/bible.svg", iconSel: "qrc:/resource/bible_selected.svg" }
                    ]
                    delegate: Item {
                        Layout.fillWidth: true
                        height: 60

                        Rectangle {
                            anchors.centerIn: parent
                            width: 52
                            height: 52
                            radius: Theme.radiusMedium
                            color: window.currentTabIndex === index ? Theme.primaryLight : (railArea.containsMouse ? Theme.surfaceHover : "transparent")
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: 4

                            Image {
                                source: window.currentTabIndex === index ? modelData.iconSel : modelData.icon
                                width: 22
                                height: 22
                                sourceSize: Qt.size(22, 22)
                                anchors.horizontalCenter: parent.horizontalCenter
                            }

                            Text {
                                text: modelData.label
                                font.pixelSize: 11
                                font.bold: window.currentTabIndex === index
                                color: window.currentTabIndex === index ? Theme.primary : Theme.textSecondary
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }

                        MouseArea {
                            id: railArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.currentTabIndex = index
                        }
                    }
                }
            }
        }

        // Main Content + Mobile Bottom Bar
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: window.currentTabIndex

                MapPage {
                    id: mapPage
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    onOpenBibleRequested: function(book, ch, v) { window.openBibleAt(book, ch, v); }
                }

                Loader {
                    id: biblePageLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    source: "views/BibleReaderPage.qml"
                }
            }

            Connections {
                target: biblePageLoader.item
                ignoreUnknownSignals: true
                function onReturnToMapRequested() {
                    window.currentTabIndex = 0;
                }
            }

            // Mobile Bottom Navigation Bar
            Rectangle {
                visible: !window.isWide
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.bottomNavHeight
                color: Theme.surface

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.border
                    anchors.top: parent.top
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: 0

                    Repeater {
                        model: [
                            { label: "地图", icon: "qrc:/resource/map.svg", iconSel: "qrc:/resource/map_selected.svg" },
                            { label: "圣经", icon: "qrc:/resource/bible.svg", iconSel: "qrc:/resource/bible_selected.svg" }
                        ]
                        delegate: Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                Image {
                                    source: window.currentTabIndex === index ? modelData.iconSel : modelData.icon
                                    width: 22
                                    height: 22
                                    sourceSize: Qt.size(22, 22)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: 12
                                    font.bold: window.currentTabIndex === index
                                    color: window.currentTabIndex === index ? Theme.primary : Theme.textSecondary
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }

                            TapHandler {
                                onTapped: window.currentTabIndex = index
                            }
                        }
                    }
                }
            }
        }
    }
}
