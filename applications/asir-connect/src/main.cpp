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

namespace {

QString runNmcli(const QStringList &args, int timeoutMs = 3000)
{
    QProcess proc;
    proc.start(QStringLiteral("nmcli"), args);
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        return QStringLiteral("(nmcli timed out)");
    }
    const QString out = QString::fromUtf8(proc.readAllStandardOutput()).trimmed();
    if (!out.isEmpty())
        return out;
    const QString err = QString::fromUtf8(proc.readAllStandardError()).trimmed();
    return err.isEmpty() ? QStringLiteral("(none)") : err;
}

} // namespace

class ConnectBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap state READ state NOTIFY updated)
    Q_PROPERTY(QString devices READ devices NOTIFY updated)
    Q_PROPERTY(QString connections READ connections NOTIFY updated)
    Q_PROPERTY(QString wifiRadio READ wifiRadio NOTIFY updated)
    Q_PROPERTY(bool available READ available NOTIFY updated)

public:
    explicit ConnectBackend(QObject *parent = nullptr) : QObject(parent)
    {
        connect(&m_timer, &QTimer::timeout, this, &ConnectBackend::refresh);
        m_timer.start(4000);
        refresh();
    }

    QVariantMap state() const { return m_state; }
    QString devices() const { return m_devices; }
    QString connections() const { return m_connections; }
    QString wifiRadio() const { return m_wifiRadio; }
    bool available() const { return m_available; }

    Q_INVOKABLE void refresh()
    {
        QProcess proc;
        proc.start(QStringLiteral("/usr/libexec/asiros-system"), {QStringLiteral("--once")});
        if (proc.waitForFinished(2500) && proc.exitCode() == 0) {
            const QJsonDocument doc = QJsonDocument::fromJson(proc.readAllStandardOutput());
            if (doc.isObject()) {
                m_state = doc.object().toVariantMap();
                m_available = true;
            } else {
                m_available = false;
            }
        } else {
            m_available = false;
        }

        m_devices = runNmcli({QStringLiteral("-t"), QStringLiteral("-f"),
                              QStringLiteral("DEVICE,TYPE,STATE,CONNECTION"), QStringLiteral("device")});
        m_connections = runNmcli({QStringLiteral("-t"), QStringLiteral("-f"),
                                  QStringLiteral("NAME,TYPE,DEVICE"), QStringLiteral("connection"),
                                  QStringLiteral("show"), QStringLiteral("--active")});
        m_wifiRadio = runNmcli({QStringLiteral("radio"), QStringLiteral("wifi")});
        emit updated();
    }

    Q_INVOKABLE void toggleWifi()
    {
        const QString next = (m_wifiRadio == QLatin1String("enabled"))
            ? QStringLiteral("off")
            : QStringLiteral("on");
        runNmcli({QStringLiteral("radio"), QStringLiteral("wifi"), next});
        refresh();
    }

signals:
    void updated();

private:
    QVariantMap m_state;
    QString m_devices;
    QString m_connections;
    QString m_wifiRadio;
    bool m_available = false;
    QTimer m_timer;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Connect"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    ConnectBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("connect"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirConnect/qml/Main.qml"));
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
