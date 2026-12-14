import QtQuick
import QtQuick.Controls
import QtLocation
import QtPositioning
import "../theme"

Item {
    id: root

    property int highlightedPlaceId: -2
    property int currentRouteId: -1
    property color routeColor: Theme.primary
    property int activeRouteStopIndex: -1
    property var currentPolylinePath: []
    property var allClusters: []

    readonly property alias mapObject: mapView.map

    signal placeTapped(int placeId, string placeName)
    signal clusterTapped(var subPlaces, string title, double lat, double lon)
    signal routeStopTapped(int index)

    function centerOn(lat, lon, zoom) {
        mapView.map.center = QtPositioning.coordinate(lat, lon);
        if (zoom !== undefined) {
            mapView.map.zoomLevel = zoom;
        }
        refreshTimer.restart();
    }

    function zoomIn() {
        mapView.map.zoomLevel = Math.min(mapView.map.maximumZoomLevel, mapView.map.zoomLevel + 1);
    }

    function zoomOut() {
        mapView.map.zoomLevel = Math.max(mapView.map.minimumZoomLevel, mapView.map.zoomLevel - 1);
    }

    function resetToJerusalem() {
        centerOn(31.778, 35.235, 7);
    }

    function setRouteMode(routeId, color, stops) {
        currentRouteId = routeId;
        routeColor = color;
        activeRouteStopIndex = stops.length > 0 ? 0 : -1;
        routeModel.clear();

        var pathCoords = [];
        for (var i = 0; i < stops.length; i++) {
            var s = stops[i];
            routeModel.append({
                id: s.id,
                name_cn: s.name_cn,
                lat: s.lat,
                lon: s.lon,
                routeOrder: s.routeOrder || (i + 1)
            });
            pathCoords.push(QtPositioning.coordinate(s.lat, s.lon));
        }

        currentPolylinePath = generateSmoothPath(pathCoords);
        if (pathCoords.length > 0) {
            centerOn(pathCoords[0].latitude, pathCoords[0].longitude, 6.5);
        }
    }

    function clearRouteMode() {
        currentRouteId = -1;
        activeRouteStopIndex = -1;
        routeModel.clear();
        currentPolylinePath = [];
        refreshTimer.restart();
    }

    function refreshVisiblePlaces() {
        if (currentRouteId >= 0 || width <= 0 || height <= 0) return;

        var topLeft = mapView.map.toCoordinate(Qt.point(0, 0), false);
        var bottomRight = mapView.map.toCoordinate(Qt.point(width, height), false);
        if (!topLeft.isValid || !bottomRight.isValid) return;

        var minLat = Math.min(topLeft.latitude, bottomRight.latitude);
        var maxLat = Math.max(topLeft.latitude, bottomRight.latitude);
        var minLon = Math.min(topLeft.longitude, bottomRight.longitude);
        var maxLon = Math.max(topLeft.longitude, bottomRight.longitude);

        var items = dbManager.getVisiblePlaces(minLat, maxLat, minLon, maxLon, mapView.map.zoomLevel, width, height);
        allClusters = items;
        placeModel.clear();
        for (var i = 0; i < items.length; i++) {
            var it = items[i];
            placeModel.append({
                id: it.id,
                name_cn: it.name_cn,
                lat: it.lat,
                lon: it.lon,
                type: it.type,
                refCount: it.refCount || 0,
                isCluster: it.isCluster === true,
                count: it.count || 1,
                showLabel: it.showLabel === true
            });
        }
    }

    function generateSmoothPath(coords) {
        if (coords.length < 2) return coords;
        var result = [];
        var p = [coords[0]].concat(coords).concat([coords[coords.length - 1]]);
        var segments = 20;
        for (var i = 1; i < p.length - 2; i++) {
            var p0 = p[i - 1], p1 = p[i], p2 = p[i + 1], p3 = p[i + 2];
            for (var j = 0; j <= segments; j++) {
                if (j === segments && i < p.length - 3) continue;
                var t = j / segments, t2 = t * t, t3 = t2 * t;
                var lat = 0.5 * ((2 * p1.latitude) + (-p0.latitude + p2.latitude) * t +
                                 (2 * p0.latitude - 5 * p1.latitude + 4 * p2.latitude - p3.latitude) * t2 +
                                 (-p0.latitude + 3 * p1.latitude - 3 * p2.latitude + p3.latitude) * t3);
                var lon = 0.5 * ((2 * p1.longitude) + (-p0.longitude + p2.longitude) * t +
                                 (2 * p0.longitude - 5 * p1.longitude + 4 * p2.longitude - p3.longitude) * t2 +
                                 (-p0.longitude + 3 * p1.longitude - 3 * p2.longitude + p3.longitude) * t3);
                result.push(QtPositioning.coordinate(lat, lon));
            }
        }
        return result;
    }

    Plugin {
        id: mapPlugin
        name: "osm"
    }

    ListModel { id: placeModel }
    ListModel { id: routeModel }

    Timer {
        id: refreshTimer
        interval: 90
        repeat: false
        onTriggered: {
            root.refreshVisiblePlaces();
            scaleBar.calculateScale();
        }
    }

    MapView {
        id: mapView
        anchors.fill: parent
        map.plugin: mapPlugin
        map.center: QtPositioning.coordinate(31.778, 35.235)
        map.zoomLevel: 7
        map.onCopyrightLinkActivated: Qt.openUrlExternally(link)
        map.onCenterChanged: refreshTimer.restart()
        map.onZoomLevelChanged: refreshTimer.restart()
        onWidthChanged: refreshTimer.restart()
        onHeightChanged: refreshTimer.restart()

        Component.onCompleted: refreshTimer.restart()

        // Explore-mode clustered places
        MapItemView {
            model: root.currentRouteId < 0 ? placeModel : null
            parent: mapView.map
            delegate: MapQuickItem {
                coordinate: QtPositioning.coordinate(model.lat, model.lon)
                anchorPoint: Qt.point(sourceItem.width / 2, model.isCluster ? sourceItem.height / 2 : 10)
                z: model.id === root.highlightedPlaceId ? 10 : (model.isCluster ? 5 : (model.showLabel ? 3 : 1))

                sourceItem: Column {
                    spacing: 3

                    // Cluster numeric bubble OR place dot
                    Rectangle {
                        property bool isHl: model.id === root.highlightedPlaceId
                        width: model.isCluster ? 30 : (isHl ? 22 : (model.showLabel ? 14 : 10))
                        height: width
                        radius: width / 2
                        color: isHl ? Theme.highlight : (model.isCluster ? Theme.cluster : Theme.accent)
                        border.color: "white"
                        border.width: model.isCluster || isHl ? 2.5 : 2
                        anchors.horizontalCenter: parent.horizontalCenter

                        Text {
                            visible: model.isCluster
                            anchors.centerIn: parent
                            text: model.count
                            color: "white"
                            font.pixelSize: 12
                            font.bold: true
                        }

                        TapHandler {
                            margin: 8
                            onTapped: {
                                if (model.isCluster) {
                                    var subs = [];
                                    for (var i = 0; i < root.allClusters.length; i++) {
                                        var c = root.allClusters[i];
                                        if (c.isCluster && c.id === model.id) {
                                            subs = c.subPlaces || [];
                                            break;
                                        }
                                    }
                                    root.clusterTapped(subs, model.name_cn + " 周边 (" + model.count + "处)", model.lat, model.lon);
                                } else {
                                    root.highlightedPlaceId = model.id;
                                    root.placeTapped(model.id, model.name_cn);
                                }
                            }
                        }
                    }

                    // Clean non-overlapping label
                    Rectangle {
                        visible: !model.isCluster && (model.showLabel || model.id === root.highlightedPlaceId)
                        color: model.id === root.highlightedPlaceId ? Theme.highlight : Theme.surface
                        radius: 4
                        width: labelTxt.implicitWidth + 10
                        height: labelTxt.implicitHeight + 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        border.color: model.id === root.highlightedPlaceId ? Theme.highlight : Theme.border
                        border.width: 1

                        Text {
                            id: labelTxt
                            anchors.centerIn: parent
                            text: model.name_cn
                            color: model.id === root.highlightedPlaceId ? "white" : Theme.textPrimary
                            font.pixelSize: 11
                            font.bold: model.id === root.highlightedPlaceId
                        }

                        TapHandler {
                            onTapped: {
                                root.highlightedPlaceId = model.id;
                                root.placeTapped(model.id, model.name_cn);
                            }
                        }
                    }
                }
            }
        }

        // Route polyline
        MapItemView {
            model: root.currentRouteId >= 0 ? 1 : 0
            parent: mapView.map
            delegate: MapPolyline {
                line.width: 4
                line.color: root.routeColor
                opacity: 0.78
                path: root.currentPolylinePath
            }
        }

        // Route stop markers
        MapItemView {
            model: root.currentRouteId >= 0 ? routeModel : null
            parent: mapView.map
            delegate: MapQuickItem {
                coordinate: QtPositioning.coordinate(model.lat, model.lon)
                anchorPoint: Qt.point(sourceItem.width / 2, 14)
                z: (index === root.activeRouteStopIndex) ? 10 : 5

                sourceItem: Column {
                    spacing: 3

                    Rectangle {
                        property bool isActive: index === root.activeRouteStopIndex
                        width: isActive ? 30 : 24
                        height: width
                        radius: width / 2
                        color: root.routeColor
                        border.color: isActive ? Theme.verseHighlight : "white"
                        border.width: isActive ? 3 : 2
                        anchors.horizontalCenter: parent.horizontalCenter

                        Text {
                            anchors.centerIn: parent
                            text: model.routeOrder
                            color: "white"
                            font.pixelSize: 12
                            font.bold: true
                        }

                        TapHandler {
                            margin: 8
                            onTapped: root.routeStopTapped(index)
                        }
                    }

                    Rectangle {
                        color: (index === root.activeRouteStopIndex) ? root.routeColor : Theme.surface
                        radius: 4
                        width: stopLbl.implicitWidth + 10
                        height: stopLbl.implicitHeight + 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        border.color: root.routeColor
                        border.width: 1

                        Text {
                            id: stopLbl
                            anchors.centerIn: parent
                            text: model.name_cn
                            color: (index === root.activeRouteStopIndex) ? "white" : Theme.textPrimary
                            font.pixelSize: 11
                            font.bold: index === root.activeRouteStopIndex
                        }
                    }
                }
            }
        }
    }

    // Dynamic Scale Bar (bottom-left, away from copyright & controls)
    Item {
        id: scaleBar
        z: 3
        visible: scaleText.text !== "0 m"
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 14
        anchors.bottomMargin: 28
        width: 90
        height: 28

        property var scaleLengths: [5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000, 100000, 200000, 500000, 1000000, 2000000]

        function calculateScale() {
            if (root.width <= 0 || root.height <= 0) return;
            var c1 = mapView.map.toCoordinate(Qt.point(20, root.height - 30), false);
            var c2 = mapView.map.toCoordinate(Qt.point(80, root.height - 30), false);
            if (!c1.isValid || !c2.isValid) return;
            var dist = Math.round(c1.distanceTo(c2));
            if (dist <= 0) return;

            var f = 1.0;
            for (var i = 0; i < scaleLengths.length - 1; i++) {
                if (dist < (scaleLengths[i] + scaleLengths[i + 1]) / 2) {
                    f = scaleLengths[i] / dist;
                    dist = scaleLengths[i];
                    break;
                }
            }
            scaleLine.width = Math.max(24, Math.min(90, 60 * f));
            scaleText.text = dist < 1000 ? (dist + " m") : ((dist / 1000) < 10 ? (dist / 1000).toFixed(1) + " km" : Math.round(dist / 1000) + " km");
        }

        Column {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: 2

            Label {
                id: scaleText
                text: "0 m"
                font.pixelSize: 11
                font.bold: true
                color: Theme.textPrimary
            }

            Rectangle {
                id: scaleLine
                width: 56
                height: 3
                radius: 1.5
                color: Theme.primary
            }
        }
    }
}
