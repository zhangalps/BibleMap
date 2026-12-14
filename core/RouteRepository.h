#ifndef ROUTEREPOSITORY_H
#define ROUTEREPOSITORY_H

#include <QSqlDatabase>
#include <QVariantList>
#include <QVector>

struct RouteStopSpec {
    int placeId;
    const char *eventTitle;
    const char *eventSummary;
    const char *refBook;
    int refChapter;
    int refVerse;
    const char *refLabel;
};

struct RouteSpec {
    int id;
    const char *name;
    const char *subtitle;
    const char *color;
    QVector<RouteStopSpec> stops;
};

class RouteRepository
{
public:
    static QVariantList getAllRoutes();
    static QVariantList getRouteStops(int routeId, const QSqlDatabase &mapDb);
};

#endif // ROUTEREPOSITORY_H
