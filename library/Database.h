#pragma once

#include <QSqlDatabase>
#include <QString>

/// SQLite library storage. Each thread must use its own named connection.
namespace Database {

QString path();

/// Opens (or returns the already open) connection `name` and makes sure the schema exists.
QSqlDatabase open(const QString &connectionName);

} // namespace Database
