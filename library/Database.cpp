#include "library/Database.h"

#include <QDir>
#include <QSqlError>
#include <QSqlQuery>
#include <QStandardPaths>
#include <QDebug>

namespace Database {

QString path()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    return dir + QStringLiteral("/library.db");
}

QSqlDatabase open(const QString &connectionName)
{
    if (QSqlDatabase::contains(connectionName))
        return QSqlDatabase::database(connectionName);

    QSqlDatabase db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), connectionName);
    db.setDatabaseName(path());
    if (!db.open()) {
        qWarning() << "Cannot open library database:" << db.lastError().text();
        return db;
    }

    QSqlQuery q(db);
    q.exec(QStringLiteral("PRAGMA journal_mode=WAL"));
    q.exec(QStringLiteral("PRAGMA busy_timeout=5000"));
    q.exec(QStringLiteral("CREATE TABLE IF NOT EXISTS folders ("
                          " path TEXT PRIMARY KEY)"));
    q.exec(QStringLiteral("CREATE TABLE IF NOT EXISTS tracks ("
                          " id INTEGER PRIMARY KEY,"
                          " path TEXT NOT NULL UNIQUE,"
                          " mtime INTEGER NOT NULL,"
                          " title TEXT, artist TEXT, album TEXT, album_artist TEXT,"
                          " album_key TEXT NOT NULL,"
                          " track_no INTEGER, disc_no INTEGER,"
                          " duration_ms INTEGER,"
                          " cover_path TEXT)"));
    q.exec(QStringLiteral("CREATE INDEX IF NOT EXISTS tracks_album_key ON tracks(album_key)"));

    // Schema/data migrations, tracked with PRAGMA user_version.
    q.exec(QStringLiteral("PRAGMA user_version"));
    const int version = q.next() ? q.value(0).toInt() : 0;
    if (version < 2) {
        // v2: untagged songs are keyed as singles; force every file to be re-read.
        q.exec(QStringLiteral("UPDATE tracks SET mtime = -1"));
        q.exec(QStringLiteral("PRAGMA user_version = 2"));
    }
    return db;
}

} // namespace Database
