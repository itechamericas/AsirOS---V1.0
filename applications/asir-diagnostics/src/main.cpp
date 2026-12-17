#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

namespace {

QString runCommand(const QString &program, const QStringList &args, int timeoutMs = 3000)
{
    QProcess proc;
    proc.start(program, args);
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        return QStringLiteral("(timed out)");
    }
    const QString out = QString::fromUtf8(proc.readAllStandardOutput()).trimmed();
    if (!out.isEmpty())
        return out;
    const QString err = QString::fromUtf8(proc.readAllStandardError()).trimmed();
    return err.isEmpty() ? QStringLiteral("(none)") : err;
}

} // namespace

class DiagnosticsBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap state READ state NOTIFY updated)
    Q_PROPERTY(QString bootSummary READ bootSummary NOTIFY updated)
    Q_PROPERTY(QString failedUnits READ failedUnits NOTIFY updated)
    Q_PROPERTY(QString recentErrors READ recentErrors NOTIFY updated)
    Q_PROPERTY(bool available READ available NOTIFY updated)

public:
    explicit DiagnosticsBackend(QObject *parent = nullptr) : QObject(parent)
    {
        refresh();
    }

    QVariantMap state() const { return m_state; }
    QString bootSummary() const { return m_bootSummary; }
    QString failedUnits() const { return m_failedUnits; }
    QString recentErrors() const { return m_recentErrors; }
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

        m_bootSummary = runCommand(QStringLiteral("systemd-analyze"), {QStringLiteral("time")});
        m_failedUnits = runCommand(QStringLiteral("systemctl"),
                                   {QStringLiteral("--failed"), QStringLiteral("--no-legend"), QStringLiteral("--plain")});
        m_recentErrors = runCommand(QStringLiteral("journalctl"),
                                    {QStringLiteral("-p"), QStringLiteral("err"), QStringLiteral("-n"),
                                     QStringLiteral("25"), QStringLiteral("--no-pager"), QStringLiteral("-o"),
                                     QStringLiteral("short-iso")});
        emit updated();
    }

signals:
    void updated();

private:
    QVariantMap m_state;
    QString m_bootSummary;
    QString m_failedUnits;
    QString m_recentErrors;
    bool m_available = false;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Diagnostics"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    DiagnosticsBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("diagnostics"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirDiagnostics/qml/Main.qml"));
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
