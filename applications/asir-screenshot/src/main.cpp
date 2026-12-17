
#include <QCoreApplication>
#include <QDateTime>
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

class ShotBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString status READ status NOTIFY changed)
public:
    explicit ShotBackend(QObject *parent = nullptr) : QObject(parent)
    {
        runCmd(QStringLiteral("/usr/libexec/asiros-system"), {QStringLiteral("--once")}, 2500);
    }
    QString status() const { return m_status; }
    Q_INVOKABLE void capture()
    {
        const QString dir = QDir::homePath() + QStringLiteral("/Pictures");
        QDir().mkpath(dir);
        const QString file = dir + QStringLiteral("/asir-") + QString::number(QDateTime::currentSecsSinceEpoch()) + QStringLiteral(".png");
        m_status = runCmd(QStringLiteral("spectacle"), {QStringLiteral("--fullscreen"), QStringLiteral("--background"),
            QStringLiteral("--nonotify"), QStringLiteral("--output"), file});
        if (m_status.trimmed().isEmpty())
            m_status = QStringLiteral("Saved ") + file;
        emit changed();
    }
    Q_INVOKABLE void record()
    {
        const QString dir = QDir::homePath() + QStringLiteral("/Videos");
        QDir().mkpath(dir);
        const QString file = dir + QStringLiteral("/asir-") + QString::number(QDateTime::currentSecsSinceEpoch()) + QStringLiteral(".mp4");
        const bool started = QProcess::startDetached(QStringLiteral("wf-recorder"), {QStringLiteral("-f"), file});
        m_status = started ? QStringLiteral("Recording to ") + file + QStringLiteral(". Stop it from a terminal with: killall wf-recorder")
                           : QStringLiteral("wf-recorder is not available");
        emit changed();
    }
    Q_INVOKABLE void stopRecord()
    {
        QProcess::startDetached(QStringLiteral("killall"), {QStringLiteral("-INT"), QStringLiteral("wf-recorder")});
        m_status = QStringLiteral("Stop signal sent to wf-recorder");
        emit changed();
    }
signals:
    void changed();
private:
    QString m_status = QStringLiteral("Ready");
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Screenshot"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    ShotBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("shot"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);
    const QUrl url(QStringLiteral("qrc:/AsirScreenshot/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
