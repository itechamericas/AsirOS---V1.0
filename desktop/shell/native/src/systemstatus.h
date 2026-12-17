#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

// Live system facts for the AsirOS shell, read from /proc, /sys and the
// network interfaces. Values refresh every two seconds.
class SystemStatus : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString hostname READ hostname CONSTANT)
    Q_PROPERTY(QString userName READ userName CONSTANT)
    Q_PROPERTY(QString osName READ osName CONSTANT)
    Q_PROPERTY(QString kernelVersion READ kernelVersion CONSTANT)
    Q_PROPERTY(QString sessionType READ sessionType CONSTANT)
    Q_PROPERTY(bool apparmorEnabled READ apparmorEnabled CONSTANT)
    Q_PROPERTY(QString firewallState READ firewallState CONSTANT)
    Q_PROPERTY(QString uptime READ uptime NOTIFY statsChanged)
    Q_PROPERTY(double cpuPercent READ cpuPercent NOTIFY statsChanged)
    Q_PROPERTY(double memoryPercent READ memoryPercent NOTIFY statsChanged)
    Q_PROPERTY(QString memoryText READ memoryText NOTIFY statsChanged)
    Q_PROPERTY(QString loadAverage READ loadAverage NOTIFY statsChanged)
    Q_PROPERTY(QString ipAddress READ ipAddress NOTIFY statsChanged)

public:
    explicit SystemStatus(QObject *parent = nullptr);

    QString hostname() const;
    QString userName() const;
    QString osName() const;
    QString kernelVersion() const;
    QString sessionType() const;
    bool apparmorEnabled() const;
    QString firewallState() const;
    QString uptime() const;
    double cpuPercent() const;
    double memoryPercent() const;
    QString memoryText() const;
    QString loadAverage() const;
    QString ipAddress() const;

signals:
    void statsChanged();

private:
    void refresh();

    QTimer m_timer;
    QString m_firewall;
    QString m_uptime;
    QString m_memoryText;
    QString m_loadAverage;
    QString m_ipAddress;
    double m_cpuPercent = 0.0;
    double m_memoryPercent = 0.0;
    unsigned long long m_prevIdle = 0;
    unsigned long long m_prevTotal = 0;
};
