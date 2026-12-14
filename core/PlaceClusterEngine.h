#ifndef PLACECLUSTERENGINE_H
#define PLACECLUSTERENGINE_H

#include <QString>
#include <QVariantList>
#include <QVector>

struct PlaceRecord {
    int id = -1;
    QString nameCn;
    double lat = 0.0;
    double lon = 0.0;
    QString type;
    int refCount = 0;
};

class PlaceClusterEngine
{
public:
    void setPlaces(QVector<PlaceRecord> places);
    int totalCount() const { return m_places.size(); }

    // Returns visible single places and screen-space clusters for the current viewport.
    QVariantList computeVisibleItems(double minLat,
                                     double maxLat,
                                     double minLon,
                                     double maxLon,
                                     double zoomLevel,
                                     double viewWidth,
                                     double viewHeight) const;

    // Looks up a cached place by ID.
    bool findPlaceById(int id, PlaceRecord &outRecord) const;

private:
    QVector<PlaceRecord> m_places; // Pre-sorted by refCount DESC
};

#endif // PLACECLUSTERENGINE_H
