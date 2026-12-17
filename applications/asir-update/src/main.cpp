#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QRegularExpression>
#include <QUrl>

static QString runCmd(const QString &program, const QStringList &args, int timeoutMs = 20000)
{
    QProcess proc;
    proc.start(program, args);
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        return QStringLiteral("timed out: ") + program;
    }
    const QString out = QString::fromUtf8(proc.readAllStandardOutput());
    const QString err = QString::fromUtf8(proc.readAllStandardError());
    return out.isEmpty() ? err : out;
}

static bool safePkg(const QString &value)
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
        const QString list = runCmd(QStringLiteral("apt"), {QStringLiteral("list"), QStringLiteral("--upgradable")});
        const QString autoSec = runCmd(QStringLiteral("systemctl"), {QStringLiteral("is-enabled"), QStringLiteral("unattended-upgrades")}).trimmed();
        m_report = QStringLiteral("Automatic security updates: ") + autoSec + QStringLiteral("\n\n") + list;
        m_status = QStringLiteral("Ready");
        emit changed();
    }

    Q_INVOKABLE void changelog(const QString &pkg)
    {
        if (!safePkg(pkg)) { m_status = QStringLiteral("Enter a valid package name"); emit changed(); return; }
        m_report = runCmd(QStringLiteral("apt-get"), {QStringLiteral("changelog"), pkg});
        m_status = QStringLiteral("Changelog for ") + pkg;
        emit changed();
    }

    Q_INVOKABLE void refreshIndex()
    {
        QProcess::startDetached(QStringLiteral("pkexec"), {QStringLiteral("apt-get"), QStringLiteral("update")});
        m_status = QStringLiteral("Package index refresh requested");
        emit changed();
    }

    Q_INVOKABLE void upgrade()
    {
        QProcess::startDetached(QStringLiteral("pkexec"),
                                {QStringLiteral("sh"), QStringLiteral("-c"),
                                 QStringLiteral("apt-get update && apt-get upgrade -y")});
        m_status = QStringLiteral("Upgrade requested. Approve the password prompt.");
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
