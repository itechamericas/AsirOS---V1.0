
#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QRegularExpression>
#include <QUrl>

static QString runCmd(const QString &program, const QStringList &args, int timeoutMs = 8000)
{
    QProcess proc;
    proc.start(program, args);
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        return QStringLiteral("timed out: ") + program;
    }
    const QString out = QString::fromUtf8(proc.readAllStandardOutput());
    const QString err = QString::fromUtf8(proc.readAllStandardError());
    if (proc.exitCode() != 0 && out.trimmed().isEmpty())
        return err.trimmed().isEmpty() ? QStringLiteral("command failed") : err.trimmed();
    return out.isEmpty() ? err : out;
}

static bool safeToken(const QString &value)
{
    static const QRegularExpression re(QStringLiteral("^[A-Za-z0-9][A-Za-z0-9.+_-]*$"));
    return re.match(value).hasMatch();
}

class UpdateBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString report READ report NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)
public:
    explicit UpdateBackend(QObject *parent = nullptr) : QObject(parent) { check(); }
    QString report() const { return m_report; }
    QString status() const { return m_status; }
    Q_INVOKABLE void check()
    {
        m_status = QStringLiteral("Checking");
        m_report = runCmd(QStringLiteral("apt"), {QStringLiteral("list"), QStringLiteral("--upgradable")}, 20000);
        if (m_report.trimmed().isEmpty())
            m_report = QStringLiteral("No package list yet. Refresh the package index, then check again.");
        m_status = QStringLiteral("Ready");
        emit changed();
    }
    Q_INVOKABLE void upgrade()
    {
        QProcess::startDetached(QStringLiteral("pkexec"),
                                {QStringLiteral("sh"), QStringLiteral("-c"),
                                 QStringLiteral("apt-get update && apt-get upgrade -y")});
        m_status = QStringLiteral("Upgrade requested. Approve the password prompts.");
        emit changed();
    }
signals:
    void changed();
private:
    QString m_report;
    QString m_status;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Update"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    UpdateBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("updates"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);
    const QUrl url(QStringLiteral("qrc:/AsirUpdate/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
