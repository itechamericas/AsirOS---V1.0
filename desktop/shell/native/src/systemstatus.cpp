#include "systemstatus.h"

#include <QAbstractSocket>
#include <QFile>
#include <QHostAddress>
#include <QIODevice>
#include <QNetworkAddressEntry>
#include <QNetworkInterface>
#include <QProcess>
#include <QStringList>
#include <QSysInfo>
#include <QtGlobal>

namespace {

QString readFirstLine(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return {};
    return QString::fromUtf8(file.readLine()).trimmed();
}

QString osPrettyName()
{
    QFile file(QStringLiteral("/etc/os-release"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return QStringLiteral("AsirOS");
    const QStringList lines = QString::fromUtf8(file.readAll()).split(QLatin1Char('\n'));
    for (const QString &line : lines) {
        if (line.startsWith(QLatin1String("PRETTY_NAME="))) {
            QString value = line.mid(QLatin1String("PRETTY_NAME=").size()).trimmed();
            value.remove(QLatin1Char('"'));
            return value;
        }
    }
    return QStringLiteral("AsirOS");
}

QString probeFirewall()
{
    QProcess nft;
    nft.start(QStringLiteral("nft"), {QStringLiteral("list"), QStringLiteral("tables")});
    if (!nft.waitForStarted(1000))
        return QStringLiteral("nftables: not installed");
    if (!nft.waitForFinished(3000)) {
        nft.kill();
        return QStringLiteral("nftables: unknown");
    }
    const QStringList tables = QString::fromUtf8(nft.readAllStandardOutput())
                                   .split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    if (nft.exitCode() == 0 && !tables.isEmpty())
        return QStringLiteral("nftables: %1 table(s) loaded").arg(tables.size());
    return QStringLiteral("nftables: not visible to this session");
}

} // namespace

SystemStatus::SystemStatus(QObject *parent)
    : QObject(parent)
    , m_firewall(probeFirewall())
{
    m_timer.setInterval(2000);
    connect(&m_timer, &QTimer::timeout, this, &SystemStatus::refresh);
    m_timer.start();
    refresh();
}

QString SystemStatus::hostname() const
{
    return QSysInfo::machineHostName();
}

QString SystemStatus::userName() const
{
    return qEnvironmentVariable("USER", QStringLiteral("user"));
}

QString SystemStatus::osName() const
{
    return osPrettyName();
}

QString SystemStatus::kernelVersion() const
{
    return QSysInfo::kernelVersion();
}

QString SystemStatus::sessionType() const
{
    return qEnvironmentVariable("XDG_SESSION_TYPE", QStringLiteral("unknown"));
}

bool SystemStatus::apparmorEnabled() const
{
    return readFirstLine(QStringLiteral("/sys/module/apparmor/parameters/enabled")) == QLatin1String("Y");
}

QString SystemStatus::firewallState() const
{
    return m_firewall;
}

QString SystemStatus::uptime() const
{
    return m_uptime;
}

double SystemStatus::cpuPercent() const
{
    return m_cpuPercent;
}

double SystemStatus::memoryPercent() const
{
    return m_memoryPercent;
}

QString SystemStatus::memoryText() const
{
    return m_memoryText;
}

QString SystemStatus::loadAverage() const
{
    return m_loadAverage;
}

QString SystemStatus::ipAddress() const
{
    return m_ipAddress;
}

void SystemStatus::refresh()
{
    // Uptime: "2h 13m" / "3d 4h".
    const QString uptimeLine = readFirstLine(QStringLiteral("/proc/uptime"));
    const double seconds = uptimeLine.section(QLatin1Char(' '), 0, 0).toDouble();
    const qlonglong total = static_cast<qlonglong>(seconds);
    const qlonglong days = total / 86400;
    const qlonglong hours = (total % 86400) / 3600;
    const qlonglong minutes = (total % 3600) / 60;
    if (days > 0)
        m_uptime = QStringLiteral("%1d %2h").arg(days).arg(hours);
    else
        m_uptime = QStringLiteral("%1h %2m").arg(hours).arg(minutes);

    // CPU busy percentage since the previous sample, from the aggregate line of /proc/stat.
    QFile statFile(QStringLiteral("/proc/stat"));
    if (statFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList fields = QString::fromUtf8(statFile.readLine()).trimmed()
                                       .split(QLatin1Char(' '), Qt::SkipEmptyParts);
        if (fields.size() >= 9 && fields.first() == QLatin1String("cpu")) {
            unsigned long long values[8] = {};
            unsigned long long sum = 0;
            for (int i = 0; i < 8; ++i) {
                values[i] = fields.at(i + 1).toULongLong();
                sum += values[i];
            }
            const unsigned long long idle = values[3] + values[4]; // idle + iowait
            if (m_prevTotal > 0 && sum > m_prevTotal) {
                const double totalDelta = static_cast<double>(sum - m_prevTotal);
                const double idleDelta = static_cast<double>(idle - m_prevIdle);
                m_cpuPercent = 100.0 * (1.0 - idleDelta / totalDelta);
            }
            m_prevIdle = idle;
            m_prevTotal = sum;
        }
    }

    // Memory from /proc/meminfo (values are in KiB).
    unsigned long long memTotalKiB = 0;
    unsigned long long memAvailableKiB = 0;
    // /proc files report a size of 0, so QFile::atEnd() is true before the first read:
    // read the whole file instead of looping on atEnd().
    QFile memFile(QStringLiteral("/proc/meminfo"));
    if (memFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList memLines = QString::fromUtf8(memFile.readAll()).split(QLatin1Char('\n'));
        for (const QString &line : memLines) {
            if (line.startsWith(QLatin1String("MemTotal:"))) {
                memTotalKiB = line.mid(QLatin1String("MemTotal:").size()).trimmed()
                                  .section(QLatin1Char(' '), 0, 0).toULongLong();
            } else if (line.startsWith(QLatin1String("MemAvailable:"))) {
                memAvailableKiB = line.mid(QLatin1String("MemAvailable:").size()).trimmed()
                                      .section(QLatin1Char(' '), 0, 0).toULongLong();
            }
        }
    }
    if (memTotalKiB > 0) {
        const double usedKiB = static_cast<double>(memTotalKiB - memAvailableKiB);
        m_memoryPercent = 100.0 * usedKiB / static_cast<double>(memTotalKiB);
        m_memoryText = QStringLiteral("%1 / %2 GiB")
                           .arg(usedKiB / 1048576.0, 0, 'f', 1)
                           .arg(static_cast<double>(memTotalKiB) / 1048576.0, 0, 'f', 1);
    }

    // Load averages (1, 5, 15 minutes).
    m_loadAverage = readFirstLine(QStringLiteral("/proc/loadavg")).section(QLatin1Char(' '), 0, 2);

    // First up, non-loopback IPv4 address.
    QString ip;
    for (const QNetworkInterface &iface : QNetworkInterface::allInterfaces()) {
        const QNetworkInterface::InterfaceFlags flags = iface.flags();
        if (!flags.testFlag(QNetworkInterface::IsUp) || flags.testFlag(QNetworkInterface::IsLoopBack))
            continue;
        for (const QNetworkAddressEntry &entry : iface.addressEntries()) {
            if (entry.ip().protocol() == QAbstractSocket::IPv4Protocol) {
                ip = entry.ip().toString();
                break;
            }
        }
        if (!ip.isEmpty())
            break;
    }
    m_ipAddress = ip.isEmpty() ? QStringLiteral("offline") : ip;

    emit statsChanged();
}
