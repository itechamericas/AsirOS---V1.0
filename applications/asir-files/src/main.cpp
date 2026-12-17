#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>

static QString humanSize(qint64 bytes)
{
    if (bytes < 1024) return QString::number(bytes) + QStringLiteral(" B");
    if (bytes < 1024 * 1024) return QString::number(bytes / 1024.0, 'f', 1) + QStringLiteral(" KB");
    if (bytes < 1024LL * 1024 * 1024) return QString::number(bytes / (1024.0 * 1024.0), 'f', 1) + QStringLiteral(" MB");
    return QString::number(bytes / (1024.0 * 1024.0 * 1024.0), 'f', 2) + QStringLiteral(" GB");
}

class FilesBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString path READ path NOTIFY entriesChanged)
    Q_PROPERTY(QVariantList entries READ entries NOTIFY entriesChanged)
    Q_PROPERTY(QString status READ status NOTIFY entriesChanged)
    Q_PROPERTY(bool showHidden READ showHidden WRITE setShowHidden NOTIFY entriesChanged)
    Q_PROPERTY(QString selectedPath READ selectedPath WRITE setSelectedPath NOTIFY selectionChanged)

public:
    explicit FilesBackend(QObject *parent = nullptr) : QObject(parent)
    {
        open(QDir::homePath());
    }

    QString path() const { return m_path; }
    QVariantList entries() const { return m_entries; }
    QString status() const { return m_status; }
    bool showHidden() const { return m_showHidden; }
    QString selectedPath() const { return m_selectedPath; }

    void setShowHidden(bool on)
    {
        if (m_showHidden == on) return;
        m_showHidden = on;
        open(m_path);
    }

    void setSelectedPath(const QString &p)
    {
        if (m_selectedPath == p) return;
        m_selectedPath = p;
        emit selectionChanged();
    }

    Q_INVOKABLE void open(const QString &path)
    {
        QDir dir(path);
        if (!dir.exists()) {
            m_status = QStringLiteral("Folder does not exist");
            emit entriesChanged();
            return;
        }
        m_path = dir.absolutePath();
        m_entries.clear();
        QDir::Filters filters = QDir::AllEntries | QDir::NoDotAndDotDot;
        if (m_showHidden)
            filters |= QDir::Hidden;
        const auto infos = dir.entryInfoList(filters, QDir::DirsFirst | QDir::Name | QDir::IgnoreCase);
        for (const QFileInfo &info : infos) {
            QVariantMap row;
            row.insert(QStringLiteral("name"), info.fileName());
            row.insert(QStringLiteral("path"), info.absoluteFilePath());
            row.insert(QStringLiteral("dir"), info.isDir());
            row.insert(QStringLiteral("size"), info.isDir() ? QStringLiteral("Folder") : humanSize(info.size()));
            m_entries.append(row);
        }
        m_status = QString::number(m_entries.size()) + QStringLiteral(" items");
        emit entriesChanged();
    }

    Q_INVOKABLE void up()
    {
        QDir dir(m_path);
        if (dir.cdUp())
            open(dir.absolutePath());
    }

    Q_INVOKABLE void home() { open(QDir::homePath()); }

    Q_INVOKABLE void activate(const QString &path, bool isDir)
    {
        if (isDir) {
            open(path);
            return;
        }
        QProcess::startDetached(QStringLiteral("gio"), {QStringLiteral("open"), path});
    }

    Q_INVOKABLE void mkdir(const QString &name)
    {
        const QString clean = name.trimmed();
        if (clean.isEmpty() || clean.contains(QLatin1Char('/')) || clean.contains(QLatin1String(".."))) {
            m_status = QStringLiteral("Use a plain folder name");
            emit entriesChanged();
            return;
        }
        QDir dir(m_path);
        if (!dir.mkdir(clean))
            m_status = QStringLiteral("Could not create folder");
        open(m_path);
    }

    Q_INVOKABLE void copySelected()
    {
        if (m_selectedPath.isEmpty()) return;
        const QFileInfo info(m_selectedPath);
        if (!info.isFile()) {
            m_status = QStringLiteral("Select a file to duplicate");
            emit entriesChanged();
            return;
        }
        const QString dest = info.dir().filePath(info.completeBaseName() + QStringLiteral("-copy.") + info.suffix());
        m_status = QFile::copy(m_selectedPath, dest) ? QStringLiteral("Copied") : QStringLiteral("Copy failed");
        open(m_path);
    }

    Q_INVOKABLE void renameSelected(const QString &newName)
    {
        const QString clean = newName.trimmed();
        if (m_selectedPath.isEmpty() || clean.isEmpty() || clean.contains(QLatin1Char('/')) || clean.contains(QLatin1String(".."))) {
            m_status = QStringLiteral("Select an item and enter a plain name");
            emit entriesChanged();
            return;
        }
        const QFileInfo info(m_selectedPath);
        const QString dest = info.dir().filePath(clean);
        m_status = QDir().rename(m_selectedPath, dest) ? QStringLiteral("Renamed") : QStringLiteral("Rename failed");
        m_selectedPath = dest;
        emit selectionChanged();
        open(m_path);
    }

    Q_INVOKABLE void trashSelected()
    {
        if (m_selectedPath.isEmpty()) return;
        QProcess::startDetached(QStringLiteral("gio"), {QStringLiteral("trash"), m_selectedPath});
        m_status = QStringLiteral("Moved to Trash");
        m_selectedPath.clear();
        emit selectionChanged();
        open(m_path);
    }

signals:
    void entriesChanged();
    void selectionChanged();

private:
    QString m_path;
    QString m_status;
    QString m_selectedPath;
    bool m_showHidden = false;
    QVariantList m_entries;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Files"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    FilesBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("files"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirFiles/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
