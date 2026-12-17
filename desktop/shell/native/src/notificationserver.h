#pragma once

#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

// Session org.freedesktop.Notifications service. Applications that call
// notify-send land here and show up in the shell's notification panel.
class NotificationServer : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList items READ items NOTIFY itemsChanged)

public:
    explicit NotificationServer(QObject *parent = nullptr);

    QVariantList items() const;

    uint notify(const QString &appName, uint replacesId, const QString &summary, const QString &body, int expireTimeout);
    QStringList capabilities() const;
    void close(uint id);
    Q_INVOKABLE void clear();

signals:
    void itemsChanged();
    void notificationClosed(uint id, uint reason);

private:
    QVariantList m_items;
    uint m_nextId = 1;
};
