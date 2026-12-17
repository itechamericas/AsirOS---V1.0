#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>


class FilesBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString path READ path NOTIFY entriesChanged)
    Q_PROPERTY(QVariantList entries READ entries NOTIFY entriesChanged)
    Q_PROPERTY(QString status READ status NOTIFY entriesChanged)

public:
    explicit FilesBackend(QObject *parent = nullptr) : QObject(parent)
    {
        open(QDir::homePath());
    }

    QString path() const { return m_path; }
    QVariantList entries() const { return m_entries; }
    QString status() const { return m_status; }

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
        const auto infos = dir.entryInfoList(QDir::AllEntries | QDir::NoDotAndDotDot,
                                              QDir::DirsFirst | QDir::Name | QDir::IgnoreCase);
        for (const QFileInfo &info : infos) {
            QVariantMap row;
            row.insert(QStringLiteral("name"), info.fileName());
            row.insert(QStringLiteral("path"), info.absoluteFilePath());
            row.insert(QStringLiteral("dir"), info.isDir());
            row.insert(QStringLiteral("size"), info.isDir() ? QString() : QString::number(info.size()));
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

signals:
    void entriesChanged();

private:
    QString m_path;
    QString m_status;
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
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection
    );
    engine.load(url);
    return app.exec();
}

#include "main.moc"
