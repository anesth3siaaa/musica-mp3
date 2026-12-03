#include "audio/Player.h"
#include "library/Library.h"
#include "library/Playlists.h"
#include "app/Hotkeys.h"

#include <QDirIterator>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlEngine>

extern "C" {
#include <libavutil/log.h>
}

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("Musica"));
    QGuiApplication::setApplicationName(QStringLiteral("Musica"));
    QGuiApplication::setApplicationVersion(QStringLiteral("0.1.0"));
    // Wayland matches the window to platform/linux/musica.desktop by this name
    // to pick the icon; X11, Windows and some Wayland desktops use the window
    // icon directly.
    QGuiApplication::setDesktopFileName(QStringLiteral("musica"));
    QGuiApplication::setWindowIcon(QIcon(QStringLiteral(":/qt/qml/Musica/ui/assets/images/musica.svg")));

    av_log_set_level(AV_LOG_ERROR);

    // Bundled UI font (ui/assets/fonts, SIL OFL 1.1), so the app looks the same
    // whether or not Neutral Sans is installed. Also the default for Qt Quick
    // Controls (menus, tooltips, dropdowns).
    QDirIterator fonts(QStringLiteral(":/qt/qml/Musica/ui/assets/fonts"), {QStringLiteral("*.ttf")});
    while (fonts.hasNext())
        QFontDatabase::addApplicationFont(fonts.next());
    QGuiApplication::setFont(QFont(QStringLiteral("Neutral Sans")));

    Library library;
    Player player;
    qmlRegisterSingletonInstance("Musica.Core", 1, 0, "Library", &library);
    qmlRegisterSingletonInstance("Musica.Core", 1, 0, "Player", &player);
    Playlists playlists(&library);
    qmlRegisterSingletonInstance("Musica.Core", 1, 0, "Playlists", &playlists);
    Hotkeys hotkeys;
    qmlRegisterSingletonInstance("Musica.Core", 1, 0, "Hotkeys", &hotkeys);

    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(EXIT_FAILURE); }, Qt::QueuedConnection);
    engine.loadFromModule("Musica", "Main");

    return app.exec();
}
