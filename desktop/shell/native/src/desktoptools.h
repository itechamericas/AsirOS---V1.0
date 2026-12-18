#pragma once

#include <QClipboard>
#include <QObject>
#include <QStringList>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

// Clipboard history, real XDG Desktop shortcuts, recent files, and bounded home
// file search for AsirOS Fusion Shell.
class DesktopTools : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString clipboardText READ clipboardText NOTIFY clipboardChanged)
    Q_PROPERTY(QStringList clipboardHistory READ clipboardHistory NOTIFY clipboardChanged)
    Q_PROPERTY(QString desktopPath READ desktopPath CONSTANT)

public:
    explicit DesktopTools(QObject *parent = nullptr);

    QString clipboardText() const;
    QStringList clipboardHistory() const;
    QString desktopPath() const;

    Q_INVOKABLE void copyText(const QString &text);
    Q_INVOKABLE QStringList searchFiles(const QString &query) const;
    Q_INVOKABLE QVariantList desktopEntries() const;
    Q_INVOKABLE QVariantList recentFiles() const;
    Q_INVOKABLE bool createDesktopFolder(const QString &name) const;

signals:
    void clipboardChanged();

private:
    void capture();

    QString m_clipboard;
    QStringList m_history;
};
