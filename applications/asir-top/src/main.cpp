#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QHash>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QRegularExpression>
#include <QTextStream>
#include <QTimer>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>

#include <algorithm>
#include <csignal>
#include <pwd.h>
#include <sys/resource.h>
#include <unistd.h>

namespace {

QString readTextFile(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return {};
    return QString::fromUtf8(file.readAll());
}

QString runCmd(const QString &program, const QStringList &args, int timeoutMs = 4000)
{
    QProcess proc;
    proc.start(program, args);
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        return {};
    }
    return QString::fromUtf8(proc.readAllStandardOutput());
}

bool safeUnitName(const QString &unit)
{
    static const QRegularExpression re(QStringLiteral("^[A-Za-z0-9@._-]+$"));
    return re.match(unit).hasMatch() && !unit.contains(QLatin1String(".."));
}

QString userNameForUid(uid_t uid)
{
    if (struct passwd *pw = getpwuid(uid))
        return QString::fromLocal8Bit(pw->pw_name);
    return QString::number(uid);
}

QString formatUptime(double secs)
{
    const long long total = static_cast<long long>(secs);
    const long long days = total / 86400;
    const long long hours = (total % 86400) / 3600;
    const long long mins = (total % 3600) / 60;
    const long long rem = total % 60;
    if (days > 0)
        return QStringLiteral("%1d %2h %3m").arg(days).arg(hours).arg(mins);
    return QStringLiteral("%1h %2m %3s").arg(hours).arg(mins).arg(rem);
}

QString formatBytes(qulonglong b)
{
    if (b < 1024ULL) return QString::number(b) + QStringLiteral(" B");
    if (b < 1024ULL * 1024) return QString::number(b / 1024.0, 'f', 1) + QStringLiteral(" KB");
    if (b < 1024ULL * 1024 * 1024) return QString::number(b / (1024.0 * 1024.0), 'f', 1) + QStringLiteral(" MB");
    return QString::number(b / (1024.0 * 1024.0 * 1024.0), 'f', 2) + QStringLiteral(" GB");
}

struct CpuSample {
    qulonglong idle = 0;
    qulonglong total = 0;
};

} // namespace

class AsirTopBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList cores READ cores NOTIFY updated)
    Q_PROPERTY(double totalCpu READ totalCpu NOTIFY updated)
    Q_PROPERTY(QVariantList cpuHistory READ cpuHistory NOTIFY updated)
    Q_PROPERTY(QVariantList memHistory READ memHistory NOTIFY updated)
    Q_PROPERTY(QVariantMap memory READ memory NOTIFY updated)
    Q_PROPERTY(QVariantMap summary READ summary NOTIFY updated)
    Q_PROPERTY(QVariantList processes READ processes NOTIFY updated)
    Q_PROPERTY(QVariantList disks READ disks NOTIFY updated)
    Q_PROPERTY(QVariantList networks READ networks NOTIFY updated)
    Q_PROPERTY(QVariantList users READ users NOTIFY updated)
    Q_PROPERTY(QVariantList services READ services NOTIFY servicesUpdated)
    Q_PROPERTY(QVariantList startup READ startup NOTIFY servicesUpdated)
    Q_PROPERTY(QString statusMessage READ statusMessage NOTIFY statusChanged)
    Q_PROPERTY(QString sortBy READ sortBy WRITE setSortBy NOTIFY updated)
    Q_PROPERTY(QString filter READ filter WRITE setFilter NOTIFY updated)

public:
    explicit AsirTopBackend(QObject *parent = nullptr)
        : QObject(parent)
        , m_pageSizeKb(static_cast<qulonglong>(sysconf(_SC_PAGESIZE)) / 1024ULL)
    {
        connect(&m_timer, &QTimer::timeout, this, &AsirTopBackend::refreshFast);
        m_timer.start(1500);
        refreshFast();
        refreshServices();
    }

    QVariantList cores() const { return m_cores; }
    double totalCpu() const { return m_totalCpu; }
    QVariantList cpuHistory() const { return m_cpuHistory; }
    QVariantList memHistory() const { return m_memHistory; }
    QVariantMap memory() const { return m_memory; }
    QVariantMap summary() const { return m_summary; }
    QVariantList processes() const { return m_processes; }
    QVariantList disks() const { return m_disks; }
    QVariantList networks() const { return m_networks; }
    QVariantList users() const { return m_users; }
    QVariantList services() const { return m_services; }
    QVariantList startup() const { return m_startup; }
    QString statusMessage() const { return m_statusMessage; }
    QString sortBy() const { return m_sortBy; }
    QString filter() const { return m_filter; }

    void setSortBy(const QString &col)
    {
        if (m_sortBy == col) return;
        m_sortBy = col;
        refreshFast();
    }

    void setFilter(const QString &text)
    {
        if (m_filter == text) return;
        m_filter = text;
        refreshFast();
    }

    Q_INVOKABLE void refreshFast()
    {
        const qulonglong totalDelta = readCpuStat();
        readMemInfo();
        readProcesses(totalDelta);
        readDisks();
        readNetworks();
        readSummary();
        emit updated();
    }

    Q_INVOKABLE void refreshServices()
    {
        m_services.clear();
        const QString out = runCmd(QStringLiteral("systemctl"),
            {QStringLiteral("list-units"), QStringLiteral("--type=service"), QStringLiteral("--all"),
             QStringLiteral("--no-pager"), QStringLiteral("--no-legend"), QStringLiteral("--plain")});
        for (const QString &line : out.split(QLatin1Char('\n'), Qt::SkipEmptyParts)) {
            const QStringList parts = line.simplified().split(QLatin1Char(' '));
            if (parts.size() < 4) continue;
            QVariantMap row;
            row.insert(QStringLiteral("unit"), parts.at(0));
            row.insert(QStringLiteral("load"), parts.at(1));
            row.insert(QStringLiteral("active"), parts.at(2));
            row.insert(QStringLiteral("sub"), parts.at(3));
            row.insert(QStringLiteral("desc"), parts.mid(4).join(QLatin1Char(' ')));
            m_services.append(row);
        }

        m_startup.clear();
        const QString enabled = runCmd(QStringLiteral("systemctl"),
            {QStringLiteral("list-unit-files"), QStringLiteral("--type=service"),
             QStringLiteral("--state=enabled"), QStringLiteral("--no-pager"), QStringLiteral("--no-legend")});
        for (const QString &line : enabled.split(QLatin1Char('\n'), Qt::SkipEmptyParts)) {
            const QStringList parts = line.simplified().split(QLatin1Char(' '));
            if (parts.size() < 2) continue;
            QVariantMap row;
            row.insert(QStringLiteral("name"), parts.at(0));
            row.insert(QStringLiteral("state"), parts.at(1));
            row.insert(QStringLiteral("kind"), QStringLiteral("systemd service"));
            m_startup.append(row);
        }
        const QDir autostart(QStringLiteral("/etc/xdg/autostart"));
        for (const QString &entry : autostart.entryList({QStringLiteral("*.desktop")}, QDir::Files)) {
            QVariantMap row;
            row.insert(QStringLiteral("name"), entry);
            row.insert(QStringLiteral("state"), QStringLiteral("autostart"));
            row.insert(QStringLiteral("kind"), QStringLiteral("XDG autostart"));
            m_startup.append(row);
        }
        emit servicesUpdated();
    }

    Q_INVOKABLE void sendSignal(int pid, int sig)
    {
        if (pid <= 1 || pid == static_cast<int>(getpid())) {
            setStatus(QStringLiteral("Refused to signal PID ") + QString::number(pid));
            return;
        }
        if (sig != SIGTERM && sig != SIGKILL && sig != SIGSTOP && sig != SIGCONT) {
            setStatus(QStringLiteral("Unsupported signal"));
            return;
        }
        if (::kill(static_cast<pid_t>(pid), sig) == 0)
            setStatus(QStringLiteral("Sent signal %1 to PID %2").arg(sig).arg(pid));
        else
            setStatus(QStringLiteral("Could not signal PID %1 (permission denied or exited)").arg(pid));
        refreshFast();
    }

    Q_INVOKABLE void reniceProcess(int pid, int delta)
    {
        if (pid <= 1) return;
        const int cur = getpriority(PRIO_PROCESS, static_cast<id_t>(pid));
        const int next = qBound(-20, cur + delta, 19);
        if (setpriority(PRIO_PROCESS, static_cast<id_t>(pid), next) == 0)
            setStatus(QStringLiteral("Set nice of PID %1 to %2").arg(pid).arg(next));
        else
            setStatus(QStringLiteral("Could not renice PID %1 (requires privilege for higher priority)").arg(pid));
        refreshFast();
    }

    Q_INVOKABLE void serviceAction(const QString &unit, const QString &verb)
    {
        if (!safeUnitName(unit)) { setStatus(QStringLiteral("Invalid unit name")); return; }
        if (verb != QLatin1String("start") && verb != QLatin1String("stop") && verb != QLatin1String("restart")) {
            setStatus(QStringLiteral("Invalid action"));
            return;
        }
        QProcess::startDetached(QStringLiteral("pkexec"), {QStringLiteral("systemctl"), verb, unit});
        setStatus(QStringLiteral("Requested systemctl %1 %2").arg(verb, unit));
    }

signals:
    void updated();
    void servicesUpdated();
    void statusChanged();

private:
    void setStatus(const QString &msg)
    {
        m_statusMessage = msg;
        emit statusChanged();
    }

    qulonglong readCpuStat()
    {
        const QString stat = readTextFile(QStringLiteral("/proc/stat"));
        QVariantList coreList;
        qulonglong totalDelta = 1;
        for (const QString &line : stat.split(QLatin1Char('\n'), Qt::SkipEmptyParts)) {
            if (!line.startsWith(QLatin1String("cpu")))
                break;
            const QStringList parts = line.simplified().split(QLatin1Char(' '));
            if (parts.size() < 5) continue;
            const QString key = parts.at(0);
            qulonglong idle = parts.at(4).toULongLong();
            if (parts.size() > 5) idle += parts.at(5).toULongLong();
            qulonglong total = 0;
            for (int i = 1; i < parts.size(); ++i)
                total += parts.at(i).toULongLong();
            const CpuSample prev = m_prevCpu.value(key);
            const qulonglong dTotal = total > prev.total ? (total - prev.total) : 1;
            const qulonglong dIdle = idle >= prev.idle ? (idle - prev.idle) : 0;
            const double pct = qBound(0.0, 100.0 * static_cast<double>(dTotal - dIdle) / static_cast<double>(dTotal), 100.0);
            m_prevCpu.insert(key, {idle, total});
            if (key == QLatin1String("cpu")) {
                m_totalCpu = pct;
                totalDelta = dTotal;
            } else {
                QVariantMap c;
                c.insert(QStringLiteral("name"), key.toUpper());
                c.insert(QStringLiteral("pct"), pct);
                coreList.append(c);
            }
        }
        m_cores = coreList;
        m_cpuHistory.append(m_totalCpu);
        while (m_cpuHistory.size() > 60)
            m_cpuHistory.removeFirst();
        return totalDelta;
    }

    void readMemInfo()
    {
        const QString text = readTextFile(QStringLiteral("/proc/meminfo"));
        QHash<QString, qulonglong> kb;
        for (const QString &line : text.split(QLatin1Char('\n'), Qt::SkipEmptyParts)) {
            const int colon = line.indexOf(QLatin1Char(':'));
            if (colon < 0) continue;
            const QString key = line.left(colon);
            const QString val = line.mid(colon + 1).simplified().section(QLatin1Char(' '), 0, 0);
            kb.insert(key, val.toULongLong());
        }
        const qulonglong total = kb.value(QStringLiteral("MemTotal"), 1);
        const qulonglong avail = kb.value(QStringLiteral("MemAvailable"), kb.value(QStringLiteral("MemFree")));
        const qulonglong used = total > avail ? (total - avail) : 0;
        const qulonglong swapTotal = kb.value(QStringLiteral("SwapTotal"));
        const qulonglong swapFree = kb.value(QStringLiteral("SwapFree"));
        const qulonglong swapUsed = swapTotal > swapFree ? (swapTotal - swapFree) : 0;
        const double memPct = 100.0 * static_cast<double>(used) / static_cast<double>(total);
        const double swapPct = swapTotal > 0 ? (100.0 * static_cast<double>(swapUsed) / static_cast<double>(swapTotal)) : 0.0;

        m_memory.clear();
        m_memory.insert(QStringLiteral("totalGb"), QString::number(total / 1048576.0, 'f', 2));
        m_memory.insert(QStringLiteral("usedGb"), QString::number(used / 1048576.0, 'f', 2));
        m_memory.insert(QStringLiteral("availGb"), QString::number(avail / 1048576.0, 'f', 2));
        m_memory.insert(QStringLiteral("cachedGb"), QString::number(kb.value(QStringLiteral("Cached")) / 1048576.0, 'f', 2));
        m_memory.insert(QStringLiteral("buffersGb"), QString::number(kb.value(QStringLiteral("Buffers")) / 1048576.0, 'f', 2));
        m_memory.insert(QStringLiteral("pct"), memPct);
        m_memory.insert(QStringLiteral("swapTotalGb"), QString::number(swapTotal / 1048576.0, 'f', 2));
        m_memory.insert(QStringLiteral("swapUsedGb"), QString::number(swapUsed / 1048576.0, 'f', 2));
        m_memory.insert(QStringLiteral("swapPct"), swapPct);

        m_memHistory.append(memPct);
        while (m_memHistory.size() > 60)
            m_memHistory.removeFirst();
    }

    void readProcesses(qulonglong totalCpuDelta)
    {
        QDir procDir(QStringLiteral("/proc"));
        const QStringList entries = procDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
        QHash<int, qulonglong> nextProcCpu;
        QHash<QString, QPair<int, double>> userAgg;
        QList<QVariantMap> rows;
        int totalTasks = 0;
        int runningTasks = 0;
        int totalThreads = 0;
        const int coreCount = qMax(1, m_cores.size());
        const QString needle = m_filter.trimmed().toLower();

        for (const QString &name : entries) {
            bool ok = false;
            const int pid = name.toInt(&ok);
            if (!ok) continue;

            const QString stat = readTextFile(QStringLiteral("/proc/%1/stat").arg(pid));
            const int lp = stat.indexOf(QLatin1Char('('));
            const int rp = stat.lastIndexOf(QLatin1Char(')'));
            if (lp < 0 || rp <= lp) continue;
            const QString comm = stat.mid(lp + 1, rp - lp - 1);
            const QStringList fields = stat.mid(rp + 2).split(QLatin1Char(' '), Qt::SkipEmptyParts);
            if (fields.size() < 22) continue;

            const QString state = fields.at(0);
            const int ppid = fields.at(1).toInt();
            const qulonglong utime = fields.at(11).toULongLong();
            const qulonglong stime = fields.at(12).toULongLong();
            const int niceVal = fields.at(16).toInt();
            const int threads = fields.at(17).toInt();
            const qulonglong rssPages = fields.at(21).toULongLong();
            const double memMb = (static_cast<double>(rssPages * m_pageSizeKb)) / 1024.0;

            const qulonglong procTicks = utime + stime;
            nextProcCpu.insert(pid, procTicks);
            const qulonglong prevTicks = m_prevProcCpu.value(pid, procTicks);
            const qulonglong dProc = procTicks >= prevTicks ? (procTicks - prevTicks) : 0;
            const double cpuPct = qBound(0.0, 100.0 * coreCount * static_cast<double>(dProc) / static_cast<double>(totalCpuDelta), 100.0 * coreCount);

            ++totalTasks;
            totalThreads += qMax(1, threads);
            if (state == QLatin1String("R")) ++runningTasks;

            QString user = QStringLiteral("root");
            const QString statusTxt = readTextFile(QStringLiteral("/proc/%1/status").arg(pid));
            for (const QString &sl : statusTxt.split(QLatin1Char('\n'))) {
                if (sl.startsWith(QLatin1String("Uid:"))) {
                    const uid_t uid = sl.mid(4).simplified().section(QLatin1Char(' '), 0, 0).toUInt();
                    user = userNameForUid(uid);
                    break;
                }
            }
            auto &agg = userAgg[user];
            agg.first += 1;
            agg.second += memMb;

            QString cmd = readTextFile(QStringLiteral("/proc/%1/cmdline").arg(pid));
            cmd.replace(QChar('\0'), QLatin1Char(' '));
            cmd = cmd.trimmed();
            if (cmd.isEmpty()) cmd = QStringLiteral("[%1]").arg(comm);

            if (!needle.isEmpty()
                && !comm.toLower().contains(needle)
                && !cmd.toLower().contains(needle)
                && !user.toLower().contains(needle)
                && !QString::number(pid).contains(needle)) {
                continue;
            }

            QVariantMap row;
            row.insert(QStringLiteral("pid"), pid);
            row.insert(QStringLiteral("ppid"), ppid);
            row.insert(QStringLiteral("user"), user);
            row.insert(QStringLiteral("name"), comm);
            row.insert(QStringLiteral("cmd"), cmd);
            row.insert(QStringLiteral("state"), state);
            row.insert(QStringLiteral("cpu"), cpuPct);
            row.insert(QStringLiteral("memMb"), memMb);
            row.insert(QStringLiteral("threads"), threads);
            row.insert(QStringLiteral("nice"), niceVal);
            rows.append(row);
        }
        m_prevProcCpu = nextProcCpu;

        std::sort(rows.begin(), rows.end(), [this](const QVariantMap &a, const QVariantMap &b) {
            if (m_sortBy == QLatin1String("mem")) return a.value(QStringLiteral("memMb")).toDouble() > b.value(QStringLiteral("memMb")).toDouble();
            if (m_sortBy == QLatin1String("pid")) return a.value(QStringLiteral("pid")).toInt() < b.value(QStringLiteral("pid")).toInt();
            if (m_sortBy == QLatin1String("name")) return a.value(QStringLiteral("name")).toString().compare(b.value(QStringLiteral("name")).toString(), Qt::CaseInsensitive) < 0;
            return a.value(QStringLiteral("cpu")).toDouble() > b.value(QStringLiteral("cpu")).toDouble();
        });

        m_processes.clear();
        const int limit = qMin(250, rows.size());
        for (int i = 0; i < limit; ++i)
            m_processes.append(rows.at(i));

        m_users.clear();
        for (auto it = userAgg.cbegin(); it != userAgg.cend(); ++it) {
            QVariantMap u;
            u.insert(QStringLiteral("user"), it.key());
            u.insert(QStringLiteral("procs"), it.value().first);
            u.insert(QStringLiteral("memMb"), QString::number(it.value().second, 'f', 1));
            m_users.append(u);
        }

        m_summary.insert(QStringLiteral("tasks"), totalTasks);
        m_summary.insert(QStringLiteral("running"), runningTasks);
        m_summary.insert(QStringLiteral("threads"), totalThreads);
    }

    void readDisks()
    {
        m_disks.clear();
        const QString out = runCmd(QStringLiteral("df"),
            {QStringLiteral("-h"), QStringLiteral("-x"), QStringLiteral("tmpfs"),
             QStringLiteral("-x"), QStringLiteral("devtmpfs"), QStringLiteral("-x"), QStringLiteral("squashfs")});
        const QStringList lines = out.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
        for (int i = 1; i < lines.size(); ++i) {
            const QStringList p = lines.at(i).simplified().split(QLatin1Char(' '));
            if (p.size() < 6) continue;
            QVariantMap d;
            d.insert(QStringLiteral("device"), p.at(0));
            d.insert(QStringLiteral("size"), p.at(1));
            d.insert(QStringLiteral("used"), p.at(2));
            d.insert(QStringLiteral("avail"), p.at(3));
            d.insert(QStringLiteral("pct"), p.at(4));
            d.insert(QStringLiteral("mount"), p.at(5));
            m_disks.append(d);
        }
    }

    void readNetworks()
    {
        m_networks.clear();
        const QString text = readTextFile(QStringLiteral("/proc/net/dev"));
        const QStringList lines = text.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
        for (int i = 2; i < lines.size(); ++i) {
            const int colon = lines.at(i).indexOf(QLatin1Char(':'));
            if (colon < 0) continue;
            const QString iface = lines.at(i).left(colon).trimmed();
            const QStringList p = lines.at(i).mid(colon + 1).simplified().split(QLatin1Char(' '));
            if (p.size() < 10) continue;
            const qulonglong rx = p.at(0).toULongLong();
            const qulonglong tx = p.at(8).toULongLong();
            const auto prev = m_prevNet.value(iface, qMakePair(rx, tx));
            const qulonglong rxRate = rx >= prev.first ? (rx - prev.first) : 0;
            const qulonglong txRate = tx >= prev.second ? (tx - prev.second) : 0;
            m_prevNet.insert(iface, qMakePair(rx, tx));

            QVariantMap n;
            n.insert(QStringLiteral("iface"), iface);
            n.insert(QStringLiteral("rxTotal"), formatBytes(rx));
            n.insert(QStringLiteral("txTotal"), formatBytes(tx));
            n.insert(QStringLiteral("rxRate"), formatBytes(rxRate) + QStringLiteral("/s"));
            n.insert(QStringLiteral("txRate"), formatBytes(txRate) + QStringLiteral("/s"));
            m_networks.append(n);
        }
    }

    void readSummary()
    {
        const QString up = readTextFile(QStringLiteral("/proc/uptime")).section(QLatin1Char(' '), 0, 0);
        const QString load = readTextFile(QStringLiteral("/proc/loadavg")).section(QLatin1Char(' '), 0, 2);
        m_summary.insert(QStringLiteral("uptime"), formatUptime(up.toDouble()));
        m_summary.insert(QStringLiteral("load"), load);
        if (m_summary.value(QStringLiteral("gpu")).toString().isEmpty()) {
            const QString json = runCmd(QStringLiteral("/usr/libexec/asiros-system"), {QStringLiteral("--once")}, 2500);
            const QJsonDocument doc = QJsonDocument::fromJson(json.toUtf8());
            if (doc.isObject()) {
                const QJsonObject gfx = doc.object().value(QStringLiteral("graphics")).toObject();
                const QJsonObject osObj = doc.object().value(QStringLiteral("os")).toObject();
                m_summary.insert(QStringLiteral("gpu"), gfx.value(QStringLiteral("tier")).toString(QStringLiteral("unknown")));
                m_summary.insert(QStringLiteral("host"), osObj.value(QStringLiteral("host")).toString());
                m_summary.insert(QStringLiteral("kernel"), osObj.value(QStringLiteral("kernel")).toString());
            }
        }
    }

    qulonglong m_pageSizeKb = 4;
    QTimer m_timer;
    QHash<QString, CpuSample> m_prevCpu;
    QHash<int, qulonglong> m_prevProcCpu;
    QHash<QString, QPair<qulonglong, qulonglong>> m_prevNet;

    QVariantList m_cores;
    double m_totalCpu = 0.0;
    QVariantList m_cpuHistory;
    QVariantList m_memHistory;
    QVariantMap m_memory;
    QVariantMap m_summary;
    QVariantList m_processes;
    QVariantList m_disks;
    QVariantList m_networks;
    QVariantList m_users;
    QVariantList m_services;
    QVariantList m_startup;
    QString m_statusMessage = QStringLiteral("F3 Search · F5 Refresh · F9 End Task · F10 Quit");
    QString m_sortBy = QStringLiteral("cpu");
    QString m_filter;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("ASIR-TOP"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    AsirTopBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("top"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirTop/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
