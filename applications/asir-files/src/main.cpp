#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>
#include <QStorageInfo>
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

static QString formatPermissions(QFileDevice::Permissions p)
{
    QString s;
    s += (p & QFileDevice::ReadOwner)  ? QLatin1Char('r') : QLatin1Char('-');
    s += (p & QFileDevice::WriteOwner) ? QLatin1Char('w') : QLatin1Char('-');
    s += (p & QFileDevice::ExeOwner)   ? QLatin1Char('x') : QLatin1Char('-');
    s += (p & QFileDevice::ReadGroup)  ? QLatin1Char('r') : QLatin1Char('-');
    s += (p & QFileDevice::WriteGroup) ? QLatin1Char('w') : QLatin1Char('-');
    s += (p & QFileDevice::ExeGroup)   ? QLatin1Char('x') : QLatin1Char('-');
    s += (p & QFileDevice::ReadOther)  ? QLatin1Char('r') : QLatin1Char('-');
    s += (p & QFileDevice::WriteOther) ? QLatin1Char('w') : QLatin1Char('-');
    s += (p & QFileDevice::ExeOther)   ? QLatin1Char('x') : QLatin1Char('-');
    return s;
}

class FilesBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString path READ path NOTIFY entriesChanged)
    Q_PROPERTY(QVariantList entries READ entries NOTIFY entriesChanged)
    Q_PROPERTY(QVariantList favorites READ favorites CONSTANT)
    Q_PROPERTY(QVariantList volumes READ volumes NOTIFY entriesChanged)
    Q_PROPERTY(QString status READ status NOTIFY entriesChanged)
    Q_PROPERTY(bool showHidden READ showHidden WRITE setShowHidden NOTIFY entriesChanged)
    Q_PROPERTY(QString filterQuery READ filterQuery WRITE setFilterQuery NOTIFY entriesChanged)
    Q_PROPERTY(QString selectedPath READ selectedPath WRITE setSelectedPath NOTIFY selectionChanged)
    Q_PROPERTY(QVariantMap selectedInfo READ selectedInfo NOTIFY selectionChanged)

public:
    explicit FilesBackend(QObject *parent = nullptr) : QObject(parent)
    {
        open(QDir::homePath());
    }

    QString path() const { return m_path; }
    QVariantList entries() const { return m_entries; }
    QString status() const { return m_status; }
    bool showHidden() const { return m_showHidden; }
    QString filterQuery() const { return m_filterQuery; }
    QString selectedPath() const { return m_selectedPath; }

    QVariantList favorites() const
    {
        QVariantList favs;
        auto add = [&favs](const QString &label, const QString &icon, const QString &dirPath) {
            if (!dirPath.isEmpty() && QDir(dirPath).exists()) {
                QVariantMap m;
                m.insert(QStringLiteral("label"), label);
                m.insert(QStringLiteral("icon"), icon);
                m.insert(QStringLiteral("path"), dirPath);
                favs.append(m);
            }
        };
        add(QStringLiteral("Home"), QStringLiteral("⌂"), QDir::homePath());
        add(QStringLiteral("Desktop"), QStringLiteral("▣"), QStandardPaths::writableLocation(QStandardPaths::DesktopLocation));
        add(QStringLiteral("Documents"), QStringLiteral("▤"), QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation));
        add(QStringLiteral("Downloads"), QStringLiteral("↓"), QStandardPaths::writableLocation(QStandardPaths::DownloadLocation));
        add(QStringLiteral("Pictures"), QStringLiteral("◫"), QStandardPaths::writableLocation(QStandardPaths::PicturesLocation));
        add(QStringLiteral("Music"), QStringLiteral("♪"), QStandardPaths::writableLocation(QStandardPaths::MusicLocation));
        add(QStringLiteral("Videos"), QStringLiteral("▶"), QStandardPaths::writableLocation(QStandardPaths::MoviesLocation));
        return favs;
    }

    QVariantList volumes() const
    {
        QVariantList list;
        for (const QStorageInfo &st : QStorageInfo::mountedVolumes()) {
            if (!st.isValid() || !st.isReady())
                continue;
            const QString root = st.rootPath();
            if (root.startsWith(QLatin1String("/proc")) || root.startsWith(QLatin1String("/sys"))
                || root.startsWith(QLatin1String("/dev")) || root.startsWith(QLatin1String("/snap"))
                || root.startsWith(QLatin1String("/run/credentials")))
                continue;
            QVariantMap m;
            m.insert(QStringLiteral("label"), st.displayName().isEmpty() ? root : st.displayName());
            m.insert(QStringLiteral("path"), root);
            m.insert(QStringLiteral("free"), humanSize(st.bytesAvailable()));
            list.append(m);
        }
        return list;
    }

    QVariantMap selectedInfo() const
    {
        QVariantMap infoMap;
        if (m_selectedPath.isEmpty())
            return infoMap;
        const QFileInfo fi(m_selectedPath);
        if (!fi.exists())
            return infoMap;
        infoMap.insert(QStringLiteral("name"), fi.fileName());
        infoMap.insert(QStringLiteral("path"), fi.absoluteFilePath());
        infoMap.insert(QStringLiteral("isDir"), fi.isDir());
        infoMap.insert(QStringLiteral("size"), fi.isDir() ? QStringLiteral("Folder") : humanSize(fi.size()));
        infoMap.insert(QStringLiteral("permissions"), formatPermissions(fi.permissions()));
        infoMap.insert(QStringLiteral("owner"), fi.owner() + QLatin1String(":") + fi.group());
        infoMap.insert(QStringLiteral("modified"), fi.lastModified().toString(QStringLiteral("yyyy-MM-dd HH:mm")));

        QString preview;
        if (fi.isFile() && fi.size() > 0 && fi.size() < 65536) {
            QFile f(m_selectedPath);
            if (f.open(QIODevice::ReadOnly)) {
                const QByteArray bytes = f.read(2048);
                if (!bytes.contains('\0'))
                    preview = QString::fromUtf8(bytes);
            }
        }
        infoMap.insert(QStringLiteral("preview"), preview);
        return infoMap;
    }

    void setShowHidden(bool on)
    {
        if (m_showHidden == on) return;
        m_showHidden = on;
        open(m_path);
    }

    void setFilterQuery(const QString &q)
    {
        if (m_filterQuery == q) return;
        m_filterQuery = q;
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
        const QString needle = m_filterQuery.trimmed();
        for (const QFileInfo &info : infos) {
            if (!needle.isEmpty() && !info.fileName().contains(needle, Qt::CaseInsensitive))
                continue;
            QVariantMap row;
            row.insert(QStringLiteral("name"), info.fileName());
            row.insert(QStringLiteral("path"), info.absoluteFilePath());
            row.insert(QStringLiteral("dir"), info.isDir());
            row.insert(QStringLiteral("size"), info.isDir() ? QStringLiteral("Folder") : humanSize(info.size()));
            row.insert(QStringLiteral("permissions"), formatPermissions(info.permissions()));
            row.insert(QStringLiteral("modified"), info.lastModified().toString(QStringLiteral("yyyy-MM-dd HH:mm")));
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
        const QString suffix = info.suffix().isEmpty() ? QString() : (QLatin1Char('.') + info.suffix());
        const QString dest = info.dir().filePath(info.completeBaseName() + QStringLiteral("-copy") + suffix);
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

    Q_INVOKABLE void archiveSelected()
    {
        if (m_selectedPath.isEmpty()) return;
        const QFileInfo info(m_selectedPath);
        const QString outPath = info.dir().filePath(info.fileName() + QStringLiteral(".tar.gz"));
        const int rc = QProcess::execute(QStringLiteral("tar"), {
            QStringLiteral("-czf"), outPath,
            QStringLiteral("-C"), info.absolutePath(),
            info.fileName()
        });
        m_status = (rc == 0) ? QStringLiteral("Created archive ") + QFileInfo(outPath).fileName()
                             : QStringLiteral("Archive creation failed");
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
    QString m_filterQuery;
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
