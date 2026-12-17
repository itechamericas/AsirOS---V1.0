#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QRegularExpression>
#include <QUrl>

class EditorBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString text READ text WRITE setText NOTIFY changed)
    Q_PROPERTY(QString path READ path NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)
    Q_PROPERTY(bool dirty READ dirty NOTIFY changed)
    Q_PROPERTY(int lineCount READ lineCount NOTIFY changed)
    Q_PROPERTY(int wordCount READ wordCount NOTIFY changed)

public:
    QString text() const { return m_text; }
    void setText(const QString &value)
    {
        if (value == m_text) return;
        m_text = value;
        m_dirty = true;
        emit changed();
    }
    QString path() const { return m_path; }
    QString status() const { return m_status; }
    bool dirty() const { return m_dirty; }
    int lineCount() const { return m_text.isEmpty() ? 1 : m_text.count(QLatin1Char('\n')) + 1; }
    int wordCount() const
    {
        static const QRegularExpression ws(QStringLiteral("\\s+"));
        const QString trimmed = m_text.trimmed();
        return trimmed.isEmpty() ? 0 : trimmed.split(ws, Qt::SkipEmptyParts).size();
    }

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
        m_dirty = false;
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
        m_dirty = false;
        m_status = QStringLiteral("Saved");
        emit changed();
    }

    Q_INVOKABLE void replaceAll(const QString &needle, const QString &replacement)
    {
        if (needle.isEmpty()) return;
        const int count = m_text.count(needle);
        if (count == 0) {
            m_status = QStringLiteral("No matches");
            emit changed();
            return;
        }
        m_text.replace(needle, replacement);
        m_dirty = true;
        m_status = QStringLiteral("Replaced ") + QString::number(count) + QStringLiteral(" occurrences");
        emit changed();
    }

signals:
    void changed();

private:
    QString m_text;
    QString m_path;
    QString m_status = QStringLiteral("New file");
    bool m_dirty = false;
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
