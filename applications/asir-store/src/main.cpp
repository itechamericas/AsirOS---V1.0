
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

class StoreBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString results READ results NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)
public:
    explicit StoreBackend(QObject *parent = nullptr) : QObject(parent) {}
    QString results() const { return m_results; }
    QString status() const { return m_status; }
    Q_INVOKABLE void search(const QString &query)
    {
        const QString q = query.trimmed();
        if (!q.isEmpty() && !safeToken(q)) {
            m_status = QStringLiteral("Search uses letters, numbers, dot, plus and dash only");
            emit changed();
            return;
        }
        m_results = runCmd(QStringLiteral("apt-cache"), {QStringLiteral("search"), q.isEmpty() ? QStringLiteral("asiros") : q}, 20000);
        m_status = QStringLiteral("Search finished");
        emit changed();
    }
    Q_INVOKABLE void install(const QString &packageName)
    {
        if (!safeToken(packageName)) {
            m_status = QStringLiteral("Refused package name");
            emit changed();
            return;
        }
        QProcess::startDetached(QStringLiteral("pkexec"), {QStringLiteral("apt-get"), QStringLiteral("install"), QStringLiteral("-y"), packageName});
        m_status = QStringLiteral("Install requested. Approve the password prompt.");
        emit changed();
    }
    Q_INVOKABLE void flatpaks()
    {
        m_results = runCmd(QStringLiteral("flatpak"), {QStringLiteral("list")});
        m_status = QStringLiteral("Flatpak list");
        emit changed();
    }
signals:
    void changed();
private:
    QString m_results;
    QString m_status;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Store"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    StoreBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("store"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);
    const QUrl url(QStringLiteral("qrc:/AsirStore/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
