#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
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
    return out.isEmpty() ? err : out;
}

static bool safeDev(const QString &dev)
{
    static const QRegularExpression re(QStringLiteral("^/dev/[A-Za-z0-9/_-]+$"));
    return re.match(dev).hasMatch() && !dev.contains(QLatin1String(".."));
}

class DisksBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString report READ report NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)

public:
    explicit DisksBackend(QObject *parent = nullptr) : QObject(parent) { refresh(); }
    QString report() const { return m_report; }
    QString status() const { return m_status; }

    Q_INVOKABLE void refresh()
    {
        const QString blk = runCmd(QStringLiteral("lsblk"), {QStringLiteral("-o"),
            QStringLiteral("NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,MODEL")});
        const QString df = runCmd(QStringLiteral("df"), {QStringLiteral("-hT"), QStringLiteral("-x"), QStringLiteral("tmpfs"), QStringLiteral("-x"), QStringLiteral("devtmpfs")});
        m_report = QStringLiteral("=== Block Devices ===\n") + blk
                 + QStringLiteral("\n=== Mounted Filesystems ===\n") + df;
        m_status = QStringLiteral("Refreshed");
        emit changed();
    }

    Q_INVOKABLE void mountDevice(const QString &dev)
    {
        if (!safeDev(dev)) { m_status = QStringLiteral("Enter a valid /dev/... path"); emit changed(); return; }
        m_status = runCmd(QStringLiteral("udisksctl"), {QStringLiteral("mount"), QStringLiteral("-b"), dev}).trimmed();
        refresh();
    }

    Q_INVOKABLE void unmountDevice(const QString &dev)
    {
        if (!safeDev(dev)) { m_status = QStringLiteral("Enter a valid /dev/... path"); emit changed(); return; }
        m_status = runCmd(QStringLiteral("udisksctl"), {QStringLiteral("unmount"), QStringLiteral("-b"), dev}).trimmed();
        refresh();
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
    app.setApplicationName(QStringLiteral("Asir Disks"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    DisksBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("disks"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);
    const QUrl url(QStringLiteral("qrc:/AsirDisks/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
