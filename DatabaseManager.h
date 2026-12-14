#ifndef DATABASEMANAGER_H
#define DATABASEMANAGER_H

#include "core/PlaceClusterEngine.h"

#include <QObject>
#include <QSqlDatabase>
#include <QVariantList>

class DatabaseManager : public QObject
{
    Q_OBJECT

public:
    explicit DatabaseManager(QObject *parent = nullptr);
    ~DatabaseManager();

    // Map & place APIs
    Q_INVOKABLE QVariantList getAllPlaces();
    Q_INVOKABLE QVariantList getVisiblePlaces(double minLat,
                                              double maxLat,
                                              double minLon,
                                              double maxLon,
                                              double zoomLevel,
                                              double viewWidth,
                                              double viewHeight);
    Q_INVOKABLE QVariantList getPlacesInRegion(double minLat, double maxLat, double minLon, double maxLon, int zoomLevel);
    Q_INVOKABLE QVariantList getPlaceRefs(int placeId);
    Q_INVOKABLE QVariantList searchPlaces(const QString &keyword);
    Q_INVOKABLE QVariantList getTopPlaces(int limit = 12);
    Q_INVOKABLE QVariantList getRoutes();
    Q_INVOKABLE QVariantList getRouteStops(int routeId);

    // Bible APIs
    Q_INVOKABLE QVariantList getVerses(const QString &book, int chapter);
    Q_INVOKABLE QString getBookName(const QString &shortName);
    Q_INVOKABLE QVariantList getAllBooks();
    Q_INVOKABLE int getChapterCount(const QString &book);
    Q_INVOKABLE int getVerseCount(const QString &book, int chapter);

private:
    bool initDatabases();
    void loadPlaceCache();
    int resolveBookId(const QString &book) const;
    QString adapterBookName(const QString &shortName) const;

    QSqlDatabase m_mapDb;
    QSqlDatabase m_bibleDb;
    PlaceClusterEngine m_clusterEngine;
};

#endif // DATABASEMANAGER_H
