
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

class BackupBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString log READ log NOTIFY changed)
public:
    QString log() const { return m_log; }
    Q_INVOKABLE void run(const QString &destination, bool dryRun)
    {
        const QString dest = destination.trimmed();
        if (dest.contains(QLatin1String("..")) || dest.contains(QLatin1Char('\n'))
            || !(dest.startsWith(QLatin1String("/home/")) || dest.startsWith(QLatin1String("/media/"))
                 || dest.startsWith(QLatin1String("/mnt/")) || dest.startsWith(QLatin1String("/run/media/")))) {
            m_log = QStringLiteral("Destination must be under /home, /media, /mnt, or /run/media");
            emit changed();
            return;
        }
        QDir().mkpath(dest);
        QStringList args{QStringLiteral("-a"), QStringLiteral("--human-readable")};
        if (dryRun)
            args << QStringLiteral("--dry-run");
        args << QDir::homePath() + QLatin1Char('/') << dest;
        m_log = runCmd(QStringLiteral("rsync"), args, 120000);
        if (m_log.trimmed().isEmpty())
            m_log = dryRun ? QStringLiteral("Dry run finished") : QStringLiteral("Backup finished");
        emit changed();
    }
signals:
    void changed();
private:
    QString m_log;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Backup"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    BackupBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("backup"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);
    const QUrl url(QStringLiteral("qrc:/AsirBackup/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
