import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"

Item {
    id: root

    readonly property bool isWide: width >= Theme.wideBreakpoint
    property bool sidePanelOpen: true
    property bool detailOpen: false
    property var routesList: []
    property int activeRouteId: -1
    property string activeRouteName: ""
    property color activeRouteColor: Theme.primary
    property var activeRouteStops: []
    property int activeStopIndex: 0
    property var topPlaces: []

    signal openBibleRequested(string book, int chapter, int verse)

    function hasOpenOverlay() {
        return (!isWide && mobileSheet.visible) || searchOverlayDesktop.showDropdown || searchOverlayMobile.showDropdown;
    }

    function closeTopOverlay() {
        if (searchOverlayDesktop.showDropdown) searchOverlayDesktop.showDropdown = false;
        if (searchOverlayMobile.showDropdown) searchOverlayMobile.showDropdown = false;
        if (mobileSheet.visible) mobileSheet.close();
    }

    function openPlaceDetail(placeId, placeName, fromCluster) {
        mapCanvas.highlightedPlaceId = placeId;
        if (isWide) {
            sidePanelOpen = true;
            detailOpen = true;
            desktopDetailView.showPlace(placeId, placeName, fromCluster);
        } else {
            mobileDetailView.showPlace(placeId, placeName, fromCluster);
            mobileSheet.open();
        }
    }

    function openClusterDetail(subPlaces, title, lat, lon) {
        if (isWide) {
            sidePanelOpen = true;
            detailOpen = true;
            desktopDetailView.showCluster(subPlaces, title, lat, lon);
        } else {
            mobileDetailView.showCluster(subPlaces, title, lat, lon);
            mobileSheet.open();
        }
    }

    function selectSearchPlace(place) {
        mapCanvas.highlightedPlaceId = place.id;
        mapCanvas.centerOn(place.lat, place.lon, 11);
        openPlaceDetail(place.id, place.name_cn, false);
    }

    function activateRoute(route) {
        activeRouteId = route.id;
        activeRouteName = route.name;
        activeRouteColor = route.color;
        activeRouteStops = dbManager.getRouteStops(route.id);
        activeStopIndex = 0;
        mapCanvas.setRouteMode(route.id, route.color, activeRouteStops);
    }

    function clearRoute() {
        activeRouteId = -1;
        activeRouteName = "";
        activeRouteStops = [];
        activeStopIndex = 0;
        mapCanvas.clearRouteMode();
    }

    function jumpToRouteStop(index) {
        if (index < 0 || index >= activeRouteStops.length) return;
        activeStopIndex = index;
        mapCanvas.activeRouteStopIndex = index;
        var stop = activeRouteStops[index];
        mapCanvas.centerOn(stop.lat, stop.lon, 8);
    }

    Component.onCompleted: {
        routesList = dbManager.getRoutes();
        topPlaces = dbManager.getTopPlaces(12);
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Desktop Left Side Panel
        Rectangle {
            visible: root.isWide && root.sidePanelOpen
            Layout.preferredWidth: Theme.sidePanelWidth
            Layout.fillHeight: true
            color: Theme.surfaceMuted
            z: 4

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.border
                anchors.right: parent.right
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                SearchOverlay {
                    id: searchOverlayDesktop
                    Layout.fillWidth: true
                    z: 10
                    onPlaceSelected: function(place) { root.selectSearchPlace(place); }
                    onCleared: mapCanvas.highlightedPlaceId = -2
                }

                // Route selector chips
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "历史路线导览"
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.textSecondary
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: root.routesList
                            delegate: Rectangle {
                                property bool selected: root.activeRouteId === modelData.id
                                width: chipTxt.implicitWidth + 18
                                height: 30
                                radius: 15
                                color: selected ? modelData.color : Theme.surface
                                border.color: selected ? modelData.color : Theme.border
                                border.width: 1

                                Text {
                                    id: chipTxt
                                    anchors.centerIn: parent
                                    text: modelData.name
                                    font.pixelSize: 12
                                    color: selected ? "white" : Theme.textPrimary
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (selected) root.clearRoute();
                                        else root.activateRoute(modelData);
                                    }
                                }
                            }
                        }
                    }
                }

                RouteGuideBar {
                    visible: root.activeRouteId >= 0
                    Layout.fillWidth: true
                    routeName: root.activeRouteName
                    routeColor: root.activeRouteColor
                    stops: root.activeRouteStops
                    currentIndex: root.activeStopIndex
                    onStopSelected: function(idx) { root.jumpToRouteStop(idx); }
                    onInspectStopClicked: function(stop) { root.openPlaceDetail(stop.id, stop.name_cn, false); }
                    onReadRefClicked: function(book, ch, v) { root.openBibleRequested(book, ch, v); }
                    onExitRouteClicked: root.clearRoute()
                }

                // Place Detail OR Popular Places Discovery
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    PlaceDetailView {
                        id: desktopDetailView
                        visible: root.detailOpen
                        anchors.fill: parent
                        anchors.margins: 14
                        onCloseRequested: root.detailOpen = false
                        onZoomToCluster: function(lat, lon) {
                            root.detailOpen = false;
                            mapCanvas.centerOn(lat, lon, Math.min(13, mapCanvas.mapObject.zoomLevel + 2));
                        }
                        onSubPlaceSelected: function(id, name) { desktopDetailView.showPlace(id, name, true); }
                        onVerseSelected: function(book, ch, v) { root.openBibleRequested(book, ch, v); }
                    }

                    // Discovery list when no place is selected
                    ColumnLayout {
                        visible: !root.detailOpen
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        Text {
                            text: "重要圣经地点"
                            font.pixelSize: 15
                            font.bold: true
                            color: Theme.textPrimary
                        }

                        Text {
                            text: "点击地图标记或下方热门地点查看相关经文"
                            font.pixelSize: 12
                            color: Theme.textMuted
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: root.topPlaces

                            delegate: Rectangle {
                                width: ListView.view.width
                                height: 42
                                radius: Theme.radiusSmall
                                color: topArea.containsMouse ? Theme.primaryLight : Theme.surfaceMuted

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10

                                    Text {
                                        text: modelData.name_cn
                                        font.pixelSize: 14
                                        color: Theme.textPrimary
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: (modelData.refCount || 0) + " 处经文"
                                        font.pixelSize: 12
                                        color: Theme.primary
                                    }
                                }

                                MouseArea {
                                    id: topArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.selectSearchPlace(modelData)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Map Viewport
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            MapCanvas {
                id: mapCanvas
                anchors.fill: parent
                onPlaceTapped: function(id, name) { root.openPlaceDetail(id, name, false); }
                onClusterTapped: function(subs, title, lat, lon) { root.openClusterDetail(subs, title, lat, lon); }
                onRouteStopTapped: function(idx) { root.jumpToRouteStop(idx); }
            }

            // Desktop sidebar collapse/expand button
            Rectangle {
                visible: root.isWide
                z: 5
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 14
                width: 38
                height: 38
                radius: Theme.radiusSmall
                color: Theme.surface
                border.color: Theme.border
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: root.sidePanelOpen ? "◀" : "▶"
                    font.pixelSize: 13
                    color: Theme.textPrimary
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sidePanelOpen = !root.sidePanelOpen
                }
            }

            // Mobile Floating Search + Route Button
            RowLayout {
                visible: !root.isWide
                z: 5
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 14
                spacing: 8

                SearchOverlay {
                    id: searchOverlayMobile
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    onPlaceSelected: function(place) { root.selectSearchPlace(place); }
                    onCleared: mapCanvas.highlightedPlaceId = -2
                }

                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    width: 60
                    height: 44
                    radius: Theme.radiusMedium
                    color: root.activeRouteId >= 0 ? root.activeRouteColor : Theme.primary

                    Text {
                        anchors.centerIn: parent
                        text: "路线"
                        font.pixelSize: 14
                        font.bold: true
                        color: "white"
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: mobileRouteMenu.open()
                    }

                    Menu {
                        id: mobileRouteMenu
                        y: parent.height + 6

                        MenuItem {
                            text: "自由探索（清除路线）"
                            onTriggered: root.clearRoute()
                        }

                        MenuSeparator {}

                        Repeater {
                            model: root.routesList
                            MenuItem {
                                text: modelData.name
                                onTriggered: root.activateRoute(modelData)
                            }
                        }
                    }
                }
            }

            // Mobile Bottom Route Guide Card
            RouteGuideBar {
                id: mobileRouteBar
                visible: !root.isWide && root.activeRouteId >= 0 && !mobileSheet.visible
                z: 5
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 14
                routeName: root.activeRouteName
                routeColor: root.activeRouteColor
                stops: root.activeRouteStops
                currentIndex: root.activeStopIndex
                onStopSelected: function(idx) { root.jumpToRouteStop(idx); }
                onInspectStopClicked: function(stop) { root.openPlaceDetail(stop.id, stop.name_cn, false); }
                onReadRefClicked: function(book, ch, v) { root.openBibleRequested(book, ch, v); }
                onExitRouteClicked: root.clearRoute()
            }

            // Compact +/- & Reset Controls
            MapControls {
                z: 5
                anchors.right: parent.right
                anchors.bottom: mobileRouteBar.visible ? mobileRouteBar.top : parent.bottom
                anchors.rightMargin: 14
                anchors.bottomMargin: mobileRouteBar.visible ? 12 : 28
                onZoomInClicked: mapCanvas.zoomIn()
                onZoomOutClicked: mapCanvas.zoomOut()
                onResetCenterClicked: mapCanvas.resetToJerusalem()
            }
        }
    }

    // Mobile BottomSheet Popup
    Popup {
        id: mobileSheet
        width: parent.width
        height: parent.height * 0.56
        y: parent.height - height
        modal: true
        focus: true
        padding: 0
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        background: Rectangle {
            color: Theme.surface
            radius: Theme.radiusLarge
            border.color: Theme.border
            border.width: 1

            Rectangle {
                width: parent.width
                height: Theme.radiusLarge
                color: Theme.surface
                anchors.bottom: parent.bottom
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            anchors.topMargin: 10
            spacing: 10

            // Drag indicator pill
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 38
                height: 4
                radius: 2
                color: Theme.border
            }

            PlaceDetailView {
                id: mobileDetailView
                Layout.fillWidth: true
                Layout.fillHeight: true
                onCloseRequested: mobileSheet.close()
                onZoomToCluster: function(lat, lon) {
                    mobileSheet.close();
                    mapCanvas.centerOn(lat, lon, Math.min(13, mapCanvas.mapObject.zoomLevel + 2));
                }
                onSubPlaceSelected: function(id, name) { mobileDetailView.showPlace(id, name, true); }
                onVerseSelected: function(book, ch, v) {
                    mobileSheet.close();
                    root.openBibleRequested(book, ch, v);
                }
            }
        }
    }
}
