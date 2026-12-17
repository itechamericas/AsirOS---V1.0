#include "terminalsession.h"

#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Terminal"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    TerminalSession session;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("term"), &session);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirTerminal/qml/Main.qml"));
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed, &app,
        []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}
