#include "desktoptools.h"

#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QList>
#include <QPair>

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
