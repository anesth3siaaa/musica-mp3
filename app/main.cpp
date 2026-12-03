#include "audio/Player.h"
#include "library/Library.h"

#include <QGuiApplication>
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

    av_log_set_level(AV_LOG_ERROR);

    Library library;
    Player player;
    qmlRegisterSingletonInstance("Musica.Core", 1, 0, "Library", &library);
    qmlRegisterSingletonInstance("Musica.Core", 1, 0, "Player", &player);

    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(EXIT_FAILURE); }, Qt::QueuedConnection);
    engine.loadFromModule("Musica", "Main");

    return app.exec();
}
