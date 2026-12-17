
#include <QCoreApplication>
#include <QDir>
#include <QFile>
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

class EditorBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString text READ text WRITE setText NOTIFY changed)
    Q_PROPERTY(QString path READ path NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)
public:
    QString text() const { return m_text; }
    void setText(const QString &value) { if (value == m_text) return; m_text = value; emit changed(); }
    QString path() const { return m_path; }
    QString status() const { return m_status; }
    Q_INVOKABLE void openPath(const QString &path)
    {
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            m_status = QStringLiteral("Could not open");
            emit changed();
            return;
        }
        m_path = path;
        m_text = QString::fromUtf8(file.readAll());
        m_status = QStringLiteral("Opened");
        emit changed();
    }
    Q_INVOKABLE void save() { saveAs(m_path); }
    Q_INVOKABLE void saveAs(const QString &path)
    {
        if (path.trimmed().isEmpty() || path.contains(QLatin1String(".."))) {
            m_status = QStringLiteral("Choose a path");
            emit changed();
            return;
        }
        QFile file(path);
        if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
            m_status = QStringLiteral("Could not save");
            emit changed();
            return;
        }
        file.write(m_text.toUtf8());
        m_path = path;
        m_status = QStringLiteral("Saved");
        emit changed();
    }
signals:
    void changed();
private:
    QString m_text;
    QString m_path;
    QString m_status = QStringLiteral("New file");
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Editor"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    EditorBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("editor"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);
    const QUrl url(QStringLiteral("qrc:/AsirEditor/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
