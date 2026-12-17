#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

static QString runCmd(const QString &program, const QStringList &args, int timeoutMs = 120000)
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

static bool safeBackupPath(const QString &dest)
{
    if (dest.contains(QLatin1String("..")) || dest.contains(QLatin1Char('\n')))
        return false;
    return dest.startsWith(QLatin1String("/home/"))
        || dest.startsWith(QLatin1String("/media/"))
        || dest.startsWith(QLatin1String("/mnt/"))
        || dest.startsWith(QLatin1String("/run/media/"));
}

class BackupBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString log READ log NOTIFY changed)

public:
    QString log() const { return m_log; }

    Q_INVOKABLE void run(const QString &destination, bool dryRun, bool excludeCaches)
    {
        const QString dest = destination.trimmed();
        if (!safeBackupPath(dest)) {
            m_log = QStringLiteral("Destination must be under /home, /media, /mnt, or /run/media");
            emit changed();
            return;
        }
        QDir().mkpath(dest);
        QStringList args{QStringLiteral("-a"), QStringLiteral("--human-readable"), QStringLiteral("--stats")};
        if (dryRun) args << QStringLiteral("--dry-run");
        if (excludeCaches) args << QStringLiteral("--exclude=.cache") << QStringLiteral("--exclude=node_modules");
        args << QDir::homePath() + QLatin1Char('/') << dest;
        m_log = runCmd(QStringLiteral("rsync"), args);
        if (m_log.trimmed().isEmpty())
            m_log = dryRun ? QStringLiteral("Dry run finished") : QStringLiteral("Backup finished");
        emit changed();
    }

    Q_INVOKABLE void restore(const QString &source, bool dryRun)
    {
        const QString src = source.trimmed();
        if (!safeBackupPath(src) || !QDir(src).exists()) {
            m_log = QStringLiteral("Source backup folder not found under /home, /media, /mnt, or /run/media");
            emit changed();
            return;
        }
        QStringList args{QStringLiteral("-a"), QStringLiteral("--human-readable"), QStringLiteral("--stats")};
        if (dryRun) args << QStringLiteral("--dry-run");
        args << src + QLatin1Char('/') << QDir::homePath() + QLatin1Char('/');
        m_log = runCmd(QStringLiteral("rsync"), args);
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
