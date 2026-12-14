#include "PlaceClusterEngine.h"

#include <QPointF>
#include <QRectF>
#include <QVariantMap>
#include <algorithm>
#include <cmath>

namespace {

constexpr double kPi = 3.14159265358979323846;
constexpr double kMaxMercatorLat = 85.05112878;

QPointF toMercatorPixel(double lat, double lon, double zoomLevel)
{
    double clampedLat = std::max(-kMaxMercatorLat, std::min(kMaxMercatorLat, lat));
    double scale = 256.0 * std::pow(2.0, zoomLevel);
    double x = (lon + 180.0) / 360.0 * scale;
    double latRad = clampedLat * kPi / 180.0;
    double y = (1.0 - std::log(std::tan(latRad) + 1.0 / std::cos(latRad)) / kPi) / 2.0 * scale;
    return QPointF(x, y);
}

QVariantMap placeToMap(const PlaceRecord &p)
{
    QVariantMap m;
    m["id"] = p.id;
    m["name_cn"] = p.nameCn;
    m["lat"] = p.lat;
    m["lon"] = p.lon;
    m["type"] = p.type;
    m["refCount"] = p.refCount;
    return m;
}

bool collidesWithAny(const QRectF &box, const QVector<QRectF> &occupied)
{
    for (const QRectF &r : occupied) {
        if (box.intersects(r)) {
            return true;
        }
    }
    return false;
}

} // namespace

void PlaceClusterEngine::setPlaces(QVector<PlaceRecord> places)
{
    std::sort(places.begin(), places.end(), [](const PlaceRecord &a, const PlaceRecord &b) {
        if (a.refCount != b.refCount) {
            return a.refCount > b.refCount;
        }
        return a.id < b.id;
    });
    m_places = std::move(places);
}

bool PlaceClusterEngine::findPlaceById(int id, PlaceRecord &outRecord) const
{
    for (const PlaceRecord &p : m_places) {
        if (p.id == id) {
            outRecord = p;
            return true;
        }
    }
    return false;
}

QVariantList PlaceClusterEngine::computeVisibleItems(double minLat,
                                                       double maxLat,
                                                       double minLon,
                                                       double maxLon,
                                                       double zoomLevel,
                                                       double viewWidth,
                                                       double viewHeight) const
{
    QVariantList result;
    if (m_places.isEmpty() || viewWidth <= 0 || viewHeight <= 0) {
        return result;
    }

    // Pad viewport bounds slightly so markers near edges do not pop abruptly
    double latPad = (maxLat - minLat) * 0.15;
    double lonPad = (maxLon - minLon) * 0.15;
    double qMinLat = minLat - latPad;
    double qMaxLat = maxLat + latPad;
    double qMinLon = minLon - lonPad;
    double qMaxLon = maxLon + lonPad;

    struct ProjectedPlace {
        const PlaceRecord *record;
        QPointF px;
    };
    QVector<ProjectedPlace> inView;
    inView.reserve(256);

    for (const PlaceRecord &p : m_places) {
        if (p.lat >= qMinLat && p.lat <= qMaxLat && p.lon >= qMinLon && p.lon <= qMaxLon) {
            inView.push_back({&p, toMercatorPixel(p.lat, p.lon, zoomLevel)});
        }
    }

    // Cluster radius in screen pixels shrinks as the user zooms in
    double clusterRadiusPx = 18.0;
    if (zoomLevel < 6.0) {
        clusterRadiusPx = 54.0;
    } else if (zoomLevel < 8.0) {
        clusterRadiusPx = 44.0;
    } else if (zoomLevel < 10.0) {
        clusterRadiusPx = 34.0;
    } else if (zoomLevel < 12.0) {
        clusterRadiusPx = 24.0;
    }
    const double clusterRadiusSq = clusterRadiusPx * clusterRadiusPx;

    struct Cluster {
        const PlaceRecord *anchor;
        QPointF anchorPx;
        QVariantList subPlaces;
    };
    QVector<Cluster> clusters;
    clusters.reserve(inView.size());

    for (const ProjectedPlace &item : inView) {
        bool merged = false;
        for (Cluster &c : clusters) {
            double dx = item.px.x() - c.anchorPx.x();
            double dy = item.px.y() - c.anchorPx.y();
            if ((dx * dx + dy * dy) <= clusterRadiusSq) {
                c.subPlaces.append(placeToMap(*item.record));
                merged = true;
                break;
            }
        }
        if (!merged) {
            Cluster c;
            c.anchor = item.record;
            c.anchorPx = item.px;
            c.subPlaces.append(placeToMap(*item.record));
            clusters.push_back(std::move(c));
        }
    }

    // Screen-space label collision boxes so text badges never overlap
    QVector<QRectF> occupiedLabels;
    occupiedLabels.reserve(clusters.size());

    // At very low zoom levels, only show labels for prominent places
    int minRefForLabel = 0;
    if (zoomLevel < 6.0) {
        minRefForLabel = 15;
    } else if (zoomLevel < 7.5) {
        minRefForLabel = 4;
    }

    for (const Cluster &c : clusters) {
        bool isCluster = c.subPlaces.size() > 1;
        QVariantMap out = placeToMap(*c.anchor);
        out["isCluster"] = isCluster;
        out["count"] = c.subPlaces.size();
        out["subPlaces"] = isCluster ? c.subPlaces : QVariantList();

        bool showLabel = false;
        if (!isCluster && c.anchor->refCount >= minRefForLabel) {
            double labelW = std::max(44.0, static_cast<double>(c.anchor->nameCn.size()) * 13.0 + 16.0);
            double labelH = 26.0;
            QRectF labelRect(c.anchorPx.x() - labelW * 0.5, c.anchorPx.y() + 8.0, labelW, labelH);
            if (!collidesWithAny(labelRect, occupiedLabels)) {
                occupiedLabels.push_back(labelRect);
                showLabel = true;
            }
        }
        out["showLabel"] = showLabel;
        result.append(out);
    }

    return result;
}
