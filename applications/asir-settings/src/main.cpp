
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

class SettingsBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString report READ report NOTIFY changed)
    Q_PROPERTY(QString displays READ displays NOTIFY changed)
public:
    explicit SettingsBackend(QObject *parent = nullptr) : QObject(parent) { refresh(); }
    QString report() const { return m_report; }
    QString displays() const { return m_displays; }
    Q_INVOKABLE void refresh()
    {
        m_report = runCmd(QStringLiteral("/usr/libexec/asiros-system"), {QStringLiteral("--once")});
        m_displays = runCmd(QStringLiteral("kscreen-doctor"), {QStringLiteral("-o")});
        emit changed();
    }
    Q_INVOKABLE void scale(const QString &percent)
    {
        if (percent != QLatin1String("100") && percent != QLatin1String("150") && percent != QLatin1String("200"))
            return;
        const QString factor = percent == QLatin1String("150") ? QStringLiteral("1.5")
            : percent == QLatin1String("200") ? QStringLiteral("2") : QStringLiteral("1");
        runCmd(QStringLiteral("kscreen-doctor"), {QStringLiteral("output.1.scale.") + factor});
        refresh();
    }
    Q_INVOKABLE void gestures(bool on)
    {
        runCmd(QStringLiteral("kwriteconfig6"), {QStringLiteral("--file"), QStringLiteral("kwinrc"),
            QStringLiteral("--group"), QStringLiteral("Plugins"), QStringLiteral("--key"),
            QStringLiteral("overviewEnabled"), QStringLiteral("--type"), QStringLiteral("bool"),
            on ? QStringLiteral("true") : QStringLiteral("false")});
        runCmd(QStringLiteral("busctl"), {QStringLiteral("--user"), QStringLiteral("call"),
            QStringLiteral("org.kde.KWin"), QStringLiteral("/KWin"), QStringLiteral("org.kde.KWin"),
            QStringLiteral("reconfigure")});
    }
    Q_INVOKABLE void lock()
    {
        runCmd(QStringLiteral("loginctl"), {QStringLiteral("lock-session")});
    }
signals:
    void changed();
private:
    QString m_report;
    QString m_displays;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Settings"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    SettingsBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("settings"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);
    const QUrl url(QStringLiteral("qrc:/AsirSettings/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
