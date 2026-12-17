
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

class DisksBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString report READ report NOTIFY changed)
public:
    explicit DisksBackend(QObject *parent = nullptr) : QObject(parent) { refresh(); }
    QString report() const { return m_report; }
    Q_INVOKABLE void refresh()
    {
        m_report = runCmd(QStringLiteral("lsblk"), {QStringLiteral("-o"),
            QStringLiteral("NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,MODEL")});
        const QString luks = runCmd(QStringLiteral("lsblk"), {QStringLiteral("-o"),
            QStringLiteral("NAME,FSTYPE,TYPE"), QStringLiteral("-J")});
        m_report += QStringLiteral("\n\n") + luks;
        emit changed();
    }
signals:
    void changed();
private:
    QString m_report;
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
