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
    case FirstTrackTitleRole: return a.firstTrackTitle;
    case TrackCountRole: return a.trackCount;
    case IsSingleRole: return a.isSingle;
    }
    return {};
}

QHash<int, QByteArray> AlbumModel::roleNames() const
{
    return {{KeyRole, "albumKey"}, {TitleRole, "title"}, {ArtistRole, "artist"}, {CoverRole, "cover"},
            {FirstTrackTitleRole, "firstTrackTitle"}, {TrackCountRole, "trackCount"},
            {IsSingleRole, "isSingle"}};
}

void AlbumModel::reload()
{
    QList<AlbumEntry> albums;
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.exec(QStringLiteral(
        "SELECT album_key,"
        "       MAX(album),"
        "       MAX(COALESCE(NULLIF(album_artist, ''), artist)) AS a,"
        "       MAX(cover_path),"
        "       COUNT(*),"
        "       (SELECT t2.title FROM tracks t2 WHERE t2.album_key = t.album_key"
        "        ORDER BY t2.disc_no, t2.track_no, t2.path LIMIT 1)"
        " FROM tracks t GROUP BY album_key"
        " ORDER BY lower(a), lower(COALESCE(NULLIF(MAX(album), ''), MAX(title)))"));
    while (q.next()) {
        AlbumEntry a{q.value(0).toString(), q.value(1).toString(), q.value(2).toString(),
                     q.value(3).toString(), q.value(5).toString(), q.value(4).toInt()};
        a.isSingle = a.title.isEmpty();
        if (a.isSingle)
            a.title = a.firstTrackTitle; // a single is titled after its song
        albums.append(a);
    }

    beginResetModel();
    m_albums = std::move(albums);
    endResetModel();
    emit countChanged();
}
