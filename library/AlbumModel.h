#pragma once

#include <QAbstractListModel>
#include <QList>

struct AlbumEntry
{
    QString key;
    QString title;
    QString artist;
    QString coverPath;
};

class AlbumModel : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
public:
    enum Role { KeyRole = Qt::UserRole + 1, TitleRole, ArtistRole, CoverRole };

    using QAbstractListModel::QAbstractListModel;

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    void reload(); // re-query from the main-thread DB connection

signals:
    void countChanged();

private:
    QList<AlbumEntry> m_albums;
};
