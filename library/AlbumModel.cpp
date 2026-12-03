#include "library/AlbumModel.h"

#include "library/Database.h"

#include <QSqlQuery>
#include <QUrl>

int AlbumModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_albums.size());
}

QVariant AlbumModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_albums.size())
        return {};
    const AlbumEntry &a = m_albums.at(index.row());
    switch (role) {
    case KeyRole: return a.key;
    case TitleRole: return a.title;
    case ArtistRole: return a.artist;
    case CoverRole: return a.coverPath.isEmpty() ? QUrl() : QUrl::fromLocalFile(a.coverPath);
    }
    return {};
}

QHash<int, QByteArray> AlbumModel::roleNames() const
{
    return {{KeyRole, "albumKey"}, {TitleRole, "title"}, {ArtistRole, "artist"}, {CoverRole, "cover"}};
}

void AlbumModel::reload()
{
    QList<AlbumEntry> albums;
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.exec(QStringLiteral(
        "SELECT album_key,"
        "       MAX(album),"
        "       MAX(COALESCE(NULLIF(album_artist, ''), artist)) AS a,"
        "       MAX(cover_path)"
        " FROM tracks GROUP BY album_key"
        " ORDER BY lower(a), lower(MAX(album))"));
    while (q.next())
        albums.append({q.value(0).toString(), q.value(1).toString(), q.value(2).toString(),
                       q.value(3).toString()});

    beginResetModel();
    m_albums = std::move(albums);
    endResetModel();
    emit countChanged();
}
