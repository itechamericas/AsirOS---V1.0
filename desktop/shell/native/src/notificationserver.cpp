#include "notificationserver.h"

#include <QDBusAbstractAdaptor>
#include <QDBusConnection>
#include <QDateTime>
#include <QTimer>
#include <QVariantMap>

class NotificationAdaptor : public QDBusAbstractAdaptor
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.Notifications")

public:
    explicit NotificationAdaptor(NotificationServer *server)
        : QDBusAbstractAdaptor(server)
        , m_server(server)
    {
        connect(server, &NotificationServer::notificationClosed, this,
                [this](uint id, uint reason) { emit NotificationClosed(id, reason); });
    }

signals:
    void NotificationClosed(uint id, uint reason);
    void ActionInvoked(uint id, const QString &actionKey);

public slots:
    uint Notify(const QString &appName, uint replacesId, const QString &appIcon, const QString &summary,
                const QString &body, const QStringList &actions, const QVariantMap &hints, int expireTimeout)
    {
        Q_UNUSED(appIcon)
        Q_UNUSED(actions)
        Q_UNUSED(hints)
        return m_server->notify(appName, replacesId, summary, body, expireTimeout);
    }

    void CloseNotification(uint id) { m_server->close(id); }

    QStringList GetCapabilities() { return m_server->capabilities(); }

    QString GetServerInformation(QString &vendor, QString &version, QString &specVersion)
    {
        vendor = QStringLiteral("AsirOS");
        version = QStringLiteral("1.0");
        specVersion = QStringLiteral("1.2");
        return QStringLiteral("AsirOS");
    }

private:
    NotificationServer *m_server;
};

NotificationServer::NotificationServer(QObject *parent)
    : QObject(parent)
{
    new NotificationAdaptor(this);
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.registerService(QStringLiteral("org.freedesktop.Notifications")))
        return;
    bus.registerObject(QStringLiteral("/org/freedesktop/Notifications"), this);
}

QVariantList NotificationServer::items() const
{
    return m_items;
}

QStringList NotificationServer::capabilities() const
{
    return {QStringLiteral("body"), QStringLiteral("persistence")};
}

uint NotificationServer::notify(const QString &appName, uint replacesId, const QString &summary,
                                const QString &body, int expireTimeout)
{
    const uint id = replacesId > 0 ? replacesId : m_nextId++;
    QVariantMap row;
    row.insert(QStringLiteral("id"), id);
    row.insert(QStringLiteral("appName"), appName.isEmpty() ? QStringLiteral("AsirOS") : appName);
    row.insert(QStringLiteral("title"), summary);
    row.insert(QStringLiteral("body"), body);
    row.insert(QStringLiteral("time"), QDateTime::currentDateTime().toString(QStringLiteral("HH:mm")));

    bool replaced = false;
    for (int i = 0; i < m_items.size(); ++i) {
        if (m_items.at(i).toMap().value(QStringLiteral("id")).toUInt() == id) {
            m_items[i] = row;
            replaced = true;
            break;
        }
    }
    if (!replaced)
        m_items.prepend(row);
    while (m_items.size() > 40)
        m_items.removeLast();
    emit itemsChanged();

    const int timeout = expireTimeout < 0 ? 5000 : expireTimeout;
    if (timeout > 0) {
        QTimer::singleShot(timeout, this, [this, id]() { close(id); });
    }
    return id;
}

void NotificationServer::close(uint id)
{
    const int before = m_items.size();
    for (int i = m_items.size() - 1; i >= 0; --i) {
        if (m_items.at(i).toMap().value(QStringLiteral("id")).toUInt() == id)
            m_items.removeAt(i);
    }
    if (m_items.size() != before) {
        emit itemsChanged();
        emit notificationClosed(id, 2);
    }
}

void NotificationServer::clear()
{
    const auto copy = m_items;
    m_items.clear();
    emit itemsChanged();
    for (const QVariant &item : copy)
        emit notificationClosed(item.toMap().value(QStringLiteral("id")).toUInt(), 3);
}

#include "notificationserver.moc"
