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
    explicit StoreBackend(QObject *parent = nullptr) : QObject(parent) { installed(); }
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
        m_results = runCmd(QStringLiteral("apt-cache"), {QStringLiteral("search"), q.isEmpty() ? QStringLiteral("asiros") : q});
        m_status = QStringLiteral("APT search finished");
        emit changed();
    }

    Q_INVOKABLE void installed()
    {
        m_results = runCmd(QStringLiteral("dpkg-query"), {QStringLiteral("-W"), QStringLiteral("-f=${Package}\t${Version}\n")});
        m_status = QStringLiteral("Installed packages");
        emit changed();
    }

    Q_INVOKABLE void install(const QString &packageName)
    {
        if (!safeToken(packageName)) { m_status = QStringLiteral("Refused package name"); emit changed(); return; }
        QProcess::startDetached(QStringLiteral("pkexec"), {QStringLiteral("apt-get"), QStringLiteral("install"), QStringLiteral("-y"), packageName});
        m_status = QStringLiteral("Install requested for ") + packageName;
        emit changed();
    }

    Q_INVOKABLE void remove(const QString &packageName)
    {
        if (!safeToken(packageName)) { m_status = QStringLiteral("Refused package name"); emit changed(); return; }
        QProcess::startDetached(QStringLiteral("pkexec"), {QStringLiteral("apt-get"), QStringLiteral("remove"), QStringLiteral("-y"), packageName});
        m_status = QStringLiteral("Removal requested for ") + packageName;
        emit changed();
    }

    Q_INVOKABLE void flatpaks()
    {
        m_results = runCmd(QStringLiteral("flatpak"), {QStringLiteral("list")});
        m_status = QStringLiteral("Installed Flatpaks");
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
