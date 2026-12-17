#pragma once

#include <QClipboard>
#include <QObject>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

// Clipboard history for the session, and a bounded filename search under the
// user's home directory. Both are used by the launcher and Settings.
class DesktopTools : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString clipboardText READ clipboardText NOTIFY clipboardChanged)
    Q_PROPERTY(QStringList clipboardHistory READ clipboardHistory NOTIFY clipboardChanged)

public:
    explicit DesktopTools(QObject *parent = nullptr);

    QString clipboardText() const;
    QStringList clipboardHistory() const;

    Q_INVOKABLE void copyText(const QString &text);
    Q_INVOKABLE QStringList searchFiles(const QString &query) const;

signals:
    void clipboardChanged();

private:
    void capture();

    QString m_clipboard;
    QStringList m_history;
};
