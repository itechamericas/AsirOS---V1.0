#include "desktoptools.h"

#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QList>
#include <QPair>
#include <QStandardPaths>
#include <QVariantMap>

#include <algorithm>

DesktopTools::DesktopTools(QObject *parent)
    : QObject(parent)
{
    if (auto *clipboard = QGuiApplication::clipboard()) {
        connect(clipboard, &QClipboard::dataChanged, this, &DesktopTools::capture);
        capture();
    }
}

QString DesktopTools::clipboardText() const
{
    return m_clipboard;
}

QStringList DesktopTools::clipboardHistory() const
{
    return m_history;
}

QString DesktopTools::desktopPath() const
{
    const QString path = QStandardPaths::writableLocation(QStandardPaths::DesktopLocation);
    return path.isEmpty() ? QDir::homePath() + QLatin1String("/Desktop") : path;
}

void DesktopTools::copyText(const QString &text)
{
    if (auto *clipboard = QGuiApplication::clipboard())
        clipboard->setText(text);
}

void DesktopTools::capture()
{
    auto *clipboard = QGuiApplication::clipboard();
    if (!clipboard)
        return;
    const QString text = clipboard->text().left(2000);
    if (text.isEmpty() || text == m_clipboard)
        return;
    m_clipboard = text;
    m_history.removeAll(text);
    m_history.prepend(text);
    while (m_history.size() > 20)
        m_history.removeLast();
    emit clipboardChanged();
}

QStringList DesktopTools::searchFiles(const QString &query) const
{
    const QString needle = query.trimmed();
    if (needle.size() < 2)
        return {};

    QStringList hits;
    QList<QPair<QString, int>> pending;
    pending.append({QDir::homePath(), 0});
    int visited = 0;
    while (!pending.isEmpty() && hits.size() < 30 && visited < 4000) {
        const auto item = pending.takeFirst();
        const QFileInfoList entries = QDir(item.first).entryInfoList(
            QDir::AllEntries | QDir::NoDotAndDotDot | QDir::NoSymLinks,
            QDir::Name | QDir::IgnoreCase);
        for (const QFileInfo &info : entries) {
            if (info.fileName().startsWith(QLatin1Char('.')))
                continue;
            ++visited;
            if (info.fileName().contains(needle, Qt::CaseInsensitive))
                hits.append(info.absoluteFilePath());
            if (info.isDir() && item.second < 4 && info.fileName() != QLatin1String("node_modules"))
                pending.append({info.absoluteFilePath(), item.second + 1});
            if (hits.size() >= 30 || visited >= 4000)
                break;
        }
    }
    return hits;
}

QVariantList DesktopTools::desktopEntries() const
{
    QVariantList out;
    const QDir dir(desktopPath());
    if (!dir.exists())
        return out;

    const QFileInfoList entries = dir.entryInfoList(
        QDir::AllEntries | QDir::NoDotAndDotDot,
        QDir::DirsFirst | QDir::Name | QDir::IgnoreCase);
    for (const QFileInfo &info : entries) {
        if (info.fileName().startsWith(QLatin1Char('.')))
            continue;
        QVariantMap item;
        QString label = info.fileName();
        const bool isDesktopShortcut = label.endsWith(QLatin1String(".desktop"), Qt::CaseInsensitive);
        if (isDesktopShortcut)
            label.chop(8);
        item.insert(QStringLiteral("name"), label);
        item.insert(QStringLiteral("fileName"), info.fileName());
        item.insert(QStringLiteral("path"), info.absoluteFilePath());
        item.insert(QStringLiteral("isDir"), info.isDir());
        item.insert(QStringLiteral("isShortcut"), isDesktopShortcut);
        item.insert(QStringLiteral("iconGlyph"),
                    info.isDir() ? QStringLiteral("📁")
                    : isDesktopShortcut ? QStringLiteral("◆")
                    : QStringLiteral("📄"));
        out.append(item);
        if (out.size() >= 48)
            break;
    }
    return out;
}

QVariantList DesktopTools::recentFiles() const
{
    const QList<QStandardPaths::StandardLocation> locations = {
        QStandardPaths::DocumentsLocation,
        QStandardPaths::DownloadLocation,
        QStandardPaths::DesktopLocation
    };
    QFileInfoList candidates;
    for (auto loc : locations) {
        const QString dirPath = QStandardPaths::writableLocation(loc);
        if (dirPath.isEmpty())
            continue;
        const QFileInfoList entries = QDir(dirPath).entryInfoList(
            QDir::Files | QDir::NoDotAndDotDot,
            QDir::Time);
        for (const QFileInfo &info : entries) {
            if (info.fileName().startsWith(QLatin1Char('.')))
                continue;
            candidates.append(info);
            if (candidates.size() >= 60)
                break;
        }
    }
    std::sort(candidates.begin(), candidates.end(), [](const QFileInfo &a, const QFileInfo &b) {
        return a.lastModified() > b.lastModified();
    });

    QVariantList out;
    for (const QFileInfo &info : candidates) {
        QVariantMap item;
        item.insert(QStringLiteral("name"), info.fileName());
        item.insert(QStringLiteral("path"), info.absoluteFilePath());
        item.insert(QStringLiteral("folder"), info.dir().dirName());
        out.append(item);
        if (out.size() >= 8)
            break;
    }
    return out;
}

bool DesktopTools::createDesktopFolder(const QString &name) const
{
    QString clean = name.trimmed();
    clean.remove(QLatin1Char('/'));
    clean.remove(QLatin1Char('\\'));
    if (clean.isEmpty() || clean == QLatin1String(".") || clean == QLatin1String(".."))
        clean = QStringLiteral("New Folder");
    QDir dir(desktopPath());
    if (!dir.exists() && !dir.mkpath(QStringLiteral(".")))
        return false;
    QString target = clean;
    int suffix = 2;
    while (dir.exists(target) && suffix < 100) {
        target = QStringLiteral("%1 %2").arg(clean).arg(suffix++);
    }
    return dir.mkdir(target);
}
