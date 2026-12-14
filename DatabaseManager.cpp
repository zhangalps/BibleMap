#include "DatabaseManager.h"
#include "core/RouteRepository.h"

#include <QDebug>
#include <QDir>
#include <QFile>
#include <QRegularExpression>
#include <QSet>
#include <QSqlError>
#include <QSqlQuery>
#include <QStandardPaths>
#include <QVariantMap>

namespace {

bool copyResourceIfMissing(const QString &resourcePath, const QString &targetPath)
{
    if (QFile::exists(targetPath)) {
        return true;
    }
    QFile res(resourcePath);
    if (!res.exists()) {
        qWarning() << "Resource not found:" << resourcePath;
        return false;
    }
    if (!res.copy(targetPath)) {
        qWarning() << "Failed to copy resource to:" << targetPath;
        return false;
    }
    QFile::setPermissions(targetPath, QFile::ReadOwner | QFile::WriteOwner | QFile::ReadUser | QFile::WriteUser);
    return true;
}

} // namespace

DatabaseManager::DatabaseManager(QObject *parent)
    : QObject(parent)
{
    if (initDatabases()) {
        loadPlaceCache();
    }
}

DatabaseManager::~DatabaseManager()
{
    if (m_mapDb.isOpen()) m_mapDb.close();
    if (m_bibleDb.isOpen()) m_bibleDb.close();
}

bool DatabaseManager::initDatabases()
{
    const QString appDataPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir dir(appDataPath);
    if (!dir.exists()) {
        dir.mkpath(".");
    }

    const QString mapDbPath = appDataPath + "/map.db";
    const QString bibleDbPath = appDataPath + "/bible.db";
    copyResourceIfMissing(":/resource/map.db", mapDbPath);
    copyResourceIfMissing(":/resource/bible.db", bibleDbPath);

    m_mapDb = QSqlDatabase::addDatabase("QSQLITE", "map_connection");
    m_mapDb.setDatabaseName(mapDbPath);
    if (!m_mapDb.open()) {
        qWarning() << "Failed to open map.db:" << m_mapDb.lastError().text() << "at" << mapDbPath;
        return false;
    }

    m_bibleDb = QSqlDatabase::addDatabase("QSQLITE", "bible_connection");
    m_bibleDb.setDatabaseName(bibleDbPath);
    if (!m_bibleDb.open()) {
        qWarning() << "Failed to open bible.db:" << m_bibleDb.lastError().text() << "at" << bibleDbPath;
        return false;
    }

    return true;
}

void DatabaseManager::loadPlaceCache()
{
    if (!m_mapDb.isOpen()) return;

    QSqlQuery query(m_mapDb);
    const bool ok = query.exec(
        "SELECT p.id, p.name_cn, p.lat, p.lon, p.type, COUNT(r.id) AS ref_count "
        "FROM places p LEFT JOIN place_refs r ON p.id = r.place_id "
        "GROUP BY p.id ORDER BY ref_count DESC, p.id ASC"
    );
    if (!ok) {
        qWarning() << "loadPlaceCache error:" << query.lastError().text();
        return;
    }

    QSet<QString> seenNames;
    QRegularExpression trailingNumRegex("\\s*(?!1$)\\d+$");
    QVector<PlaceRecord> records;
    records.reserve(1200);

    while (query.next()) {
        QString baseName = query.value(1).toString();
        baseName.remove(trailingNumRegex);
        baseName = baseName.trimmed();
        if (baseName.isEmpty() || seenNames.contains(baseName)) {
            continue;
        }
        seenNames.insert(baseName);

        PlaceRecord rec;
        rec.id = query.value(0).toInt();
        rec.nameCn = baseName;
        rec.lat = query.value(2).toDouble();
        rec.lon = query.value(3).toDouble();
        rec.type = query.value(4).toString();
        rec.refCount = query.value(5).toInt();
        records.push_back(std::move(rec));
    }

    m_clusterEngine.setPlaces(std::move(records));
}

QVariantList DatabaseManager::getAllPlaces()
{
    return getVisiblePlaces(-90.0, 90.0, -180.0, 180.0, 7.0, 800.0, 600.0);
}

QVariantList DatabaseManager::getVisiblePlaces(double minLat,
                                               double maxLat,
                                               double minLon,
                                               double maxLon,
                                               double zoomLevel,
                                               double viewWidth,
                                               double viewHeight)
{
    return m_clusterEngine.computeVisibleItems(minLat, maxLat, minLon, maxLon, zoomLevel, viewWidth, viewHeight);
}

QVariantList DatabaseManager::getPlacesInRegion(double minLat, double maxLat, double minLon, double maxLon, int zoomLevel)
{
    return m_clusterEngine.computeVisibleItems(minLat, maxLat, minLon, maxLon, static_cast<double>(zoomLevel), 800.0, 600.0);
}

QVariantList DatabaseManager::getPlaceRefs(int placeId)
{
    QVariantList list;
    if (!m_mapDb.isOpen() || !m_bibleDb.isOpen()) return list;

    QSqlQuery query(m_mapDb);
    query.prepare("SELECT book, chapter, verse FROM place_refs WHERE place_id = ? ORDER BY id ASC");
    query.addBindValue(placeId);
    if (!query.exec()) {
        qWarning() << "getPlaceRefs error:" << query.lastError().text();
        return list;
    }

    while (query.next()) {
        const QString book = adapterBookName(query.value(0).toString());
        const int chapter = query.value(1).toInt();
        const int verse = query.value(2).toInt();

        QVariantMap map;
        map["book"] = book;
        map["book_cn"] = getBookName(book);
        map["chapter"] = chapter;
        map["verse"] = verse;

        QSqlQuery bQuery(m_bibleDb);
        bQuery.prepare("SELECT content FROM verses WHERE book_id = (SELECT id FROM books WHERE short_name = ? OR name_cn = ? LIMIT 1) AND chapter = ? AND verse = ?");
        bQuery.addBindValue(book);
        bQuery.addBindValue(book);
        bQuery.addBindValue(chapter);
        bQuery.addBindValue(verse);
        map["content"] = (bQuery.exec() && bQuery.next()) ? bQuery.value(0).toString() : QString();
        list.append(map);
    }
    return list;
}

QVariantList DatabaseManager::searchPlaces(const QString &keyword)
{
    QVariantList list;
    const QString trimmed = keyword.trimmed();
    if (!m_mapDb.isOpen() || trimmed.isEmpty()) return list;

    QSqlQuery query(m_mapDb);
    query.prepare(
        "SELECT p.id, p.name_cn, p.lat, p.lon, p.type, COUNT(r.id) AS ref_count "
        "FROM places p LEFT JOIN place_refs r ON p.id = r.place_id "
        "WHERE p.name_cn LIKE ? GROUP BY p.id ORDER BY ref_count DESC LIMIT 20"
    );
    query.addBindValue("%" + trimmed + "%");

    if (query.exec()) {
        while (query.next()) {
            QVariantMap map;
            map["id"] = query.value(0).toInt();
            map["name_cn"] = query.value(1).toString();
            map["lat"] = query.value(2).toDouble();
            map["lon"] = query.value(3).toDouble();
            map["type"] = query.value(4).toString();
            map["refCount"] = query.value(5).toInt();
            list.append(map);
        }
    }
    return list;
}

QVariantList DatabaseManager::getTopPlaces(int limit)
{
    QVariantList list;
    if (!m_mapDb.isOpen()) return list;

    QSqlQuery query(m_mapDb);
    query.prepare(
        "SELECT p.id, p.name_cn, p.lat, p.lon, p.type, COUNT(r.id) AS ref_count "
        "FROM places p LEFT JOIN place_refs r ON p.id = r.place_id "
        "GROUP BY p.id ORDER BY ref_count DESC LIMIT ?"
    );
    query.addBindValue(limit);
    if (query.exec()) {
        while (query.next()) {
            QVariantMap map;
            map["id"] = query.value(0).toInt();
            map["name_cn"] = query.value(1).toString();
            map["lat"] = query.value(2).toDouble();
            map["lon"] = query.value(3).toDouble();
            map["type"] = query.value(4).toString();
            map["refCount"] = query.value(5).toInt();
            list.append(map);
        }
    }
    return list;
}

QVariantList DatabaseManager::getRoutes()
{
    return RouteRepository::getAllRoutes();
}

QVariantList DatabaseManager::getRouteStops(int routeId)
{
    return RouteRepository::getRouteStops(routeId, m_mapDb);
}

int DatabaseManager::resolveBookId(const QString &book) const
{
    if (!m_bibleDb.isOpen()) return -1;
    QSqlQuery bookQuery(m_bibleDb);
    bookQuery.prepare("SELECT id FROM books WHERE short_name = ? OR name_cn = ? LIMIT 1");
    bookQuery.addBindValue(book);
    bookQuery.addBindValue(book);
    if (bookQuery.exec() && bookQuery.next()) {
        return bookQuery.value(0).toInt();
    }
    return -1;
}

QVariantList DatabaseManager::getVerses(const QString &book, int chapter)
{
    QVariantList list;
    const int bookId = resolveBookId(book);
    if (bookId < 0) return list;

    QSqlQuery query(m_bibleDb);
    query.prepare("SELECT verse, content FROM verses WHERE book_id = ? AND chapter = ? ORDER BY verse ASC");
    query.addBindValue(bookId);
    query.addBindValue(chapter);
    if (query.exec()) {
        while (query.next()) {
            QVariantMap map;
            map["verse"] = query.value(0).toInt();
            map["content"] = query.value(1).toString();
            list.append(map);
        }
    }
    return list;
}

QString DatabaseManager::getBookName(const QString &shortName)
{
    if (!m_bibleDb.isOpen()) return shortName;
    QSqlQuery query(m_bibleDb);
    query.prepare("SELECT name_cn FROM books WHERE short_name = ? LIMIT 1");
    query.addBindValue(adapterBookName(shortName));
    if (query.exec() && query.next()) {
        return query.value(0).toString();
    }
    return shortName;
}

QVariantList DatabaseManager::getAllBooks()
{
    QVariantList list;
    if (!m_bibleDb.isOpen()) return list;

    QSqlQuery query(m_bibleDb);
    if (query.exec("SELECT id, short_name, name_cn FROM books ORDER BY id ASC")) {
        while (query.next()) {
            QVariantMap map;
            const int id = query.value(0).toInt();
            map["id"] = id;
            map["short_name"] = query.value(1).toString();
            map["name_cn"] = query.value(2).toString();
            map["is_nt"] = (id >= 40);
            list.append(map);
        }
    }
    return list;
}

int DatabaseManager::getChapterCount(const QString &book)
{
    const int bookId = resolveBookId(book);
    if (bookId < 0) return 0;

    QSqlQuery query(m_bibleDb);
    query.prepare("SELECT MAX(chapter) FROM verses WHERE book_id = ?");
    query.addBindValue(bookId);
    return (query.exec() && query.next()) ? query.value(0).toInt() : 0;
}

int DatabaseManager::getVerseCount(const QString &book, int chapter)
{
    const int bookId = resolveBookId(book);
    if (bookId < 0) return 0;

    QSqlQuery query(m_bibleDb);
    query.prepare("SELECT MAX(verse) FROM verses WHERE book_id = ? AND chapter = ?");
    query.addBindValue(bookId);
    query.addBindValue(chapter);
    return (query.exec() && query.next()) ? query.value(0).toInt() : 0;
}

QString DatabaseManager::adapterBookName(const QString &shortName) const
{
    if (shortName.isEmpty()) return shortName;
    QString lowName = shortName.toLower();
    int replaceIndex = (lowName[0].isNumber() && lowName.size() > 1) ? 1 : 0;
    lowName[replaceIndex] = lowName[replaceIndex].toUpper();
    if (lowName == "Ezk" || lowName == "Ezek") return "Eze";
    if (lowName == "Mrk") return "Mar";
    if (lowName == "Jhn") return "Joh";
    return lowName;
}
