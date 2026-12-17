#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QObject>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

class WelcomeBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString system READ system CONSTANT)
public:
    WelcomeBackend()
    {
        QProcess proc;
        proc.start(QStringLiteral("/usr/libexec/asiros-system"), {QStringLiteral("--once")});
        m_system = proc.waitForFinished(2500) ? QString::fromUtf8(proc.readAllStandardOutput()) : QString();
    }
    QString system() const { return m_system; }
private:
    QString m_system;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Welcome"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    WelcomeBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("welcome"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirWelcome/qml/Main.qml"));
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection
    );

    engine.load(url);
    return app.exec();
}

#include "main.moc"
