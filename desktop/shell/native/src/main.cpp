// AsirOS 1.0 — ADE shell program (/usr/libexec/asiros-shell-bin).
//
// Runs the ADE shell QML (top bar, dock, launcher, desktop) in its own executable instead
// of the generic `qml` tool. KWin grants privileged Wayland interfaces, such as the window
// list the dock shows, per executable (X-KDE-Wayland-Interfaces in org.asiros.shell.desktop),
// so only this program receives them, not every QML script the user runs.
//
// usage: asiros-shell-bin <shell.qml> [-- --asiros-state=<file>]
#include <QCoreApplication>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QUrl>

#include <cstdio>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("asiros-shell"));
    QGuiApplication::setOrganizationName(QStringLiteral("AsirOS"));
    QGuiApplication::setDesktopFileName(QStringLiteral("org.asiros.shell"));
    // Pop-ups and windows come and go; the shell lives as long as the session.
    QGuiApplication::setQuitOnLastWindowClosed(false);

    // Outside Plasma no platform theme may pick an icon theme; ADE ships Breeze.
    if (QIcon::themeName().isEmpty() || QIcon::themeName() == QLatin1String("hicolor"))
        QIcon::setThemeName(QStringLiteral("breeze-dark"));

    QString qmlFile;
    const QStringList args = QCoreApplication::arguments();
    for (int i = 1; i < args.size(); ++i) {
        if (args.at(i) == QLatin1String("--"))
            break;
        if (args.at(i).endsWith(QLatin1String(".qml"))) {
            qmlFile = args.at(i);
            break;
        }
    }
    if (qmlFile.isEmpty()) {
        std::fprintf(stderr, "usage: asiros-shell-bin <shell.qml> [-- --asiros-state=<file>]\n");
        return 64;
    }

    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.load(QUrl::fromLocalFile(qmlFile));
    return app.exec();
}
