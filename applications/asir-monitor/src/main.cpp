#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QTimer>
#include <QUrl>

class MonitorBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap state READ state NOTIFY stateChanged)
    Q_PROPERTY(bool available READ available NOTIFY stateChanged)

public:
    explicit MonitorBackend(QObject *parent = nullptr) : QObject(parent)
    {
        connect(&m_timer, &QTimer::timeout, this, &MonitorBackend::refresh);
        m_timer.start(2000);
        refresh();
    }

    QVariantMap state() const { return m_state; }
    bool available() const { return m_available; }

    Q_INVOKABLE void refresh()
    {
        QProcess proc;
        proc.start(QStringLiteral("/usr/libexec/asiros-system"), {QStringLiteral("--once")});
        if (!proc.waitForFinished(2500) || proc.exitCode() != 0) {
            m_available = false;
            emit stateChanged();
            return;
        }
        const QJsonDocument doc = QJsonDocument::fromJson(proc.readAllStandardOutput());
        if (!doc.isObject()) {
            m_available = false;
            emit stateChanged();
            return;
        }
        m_state = doc.object().toVariantMap();
        m_available = true;
        emit stateChanged();
    }

signals:
    void stateChanged();

private:
    QVariantMap m_state;
    bool m_available = false;
    QTimer m_timer;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Monitor"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    MonitorBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("monitor"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirMonitor/qml/Main.qml"));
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
