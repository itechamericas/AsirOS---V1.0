#include "terminalsession.h"

#include <QByteArrayView>
#include <QHash>
#include <QSocketNotifier>
#include <QtGlobal>

#include <cerrno>
#include <csignal>
#include <cstdlib>
#include <cstring>

#include <pty.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <unistd.h>

namespace {

constexpr int kMaxLines = 2000;

struct winsize makeWinSize(int columns, int rows)
{
    struct winsize ws {};
    ws.ws_col = static_cast<unsigned short>(qBound(20, columns, 400));
    ws.ws_row = static_cast<unsigned short>(qBound(5, rows, 200));
    return ws;
}

QByteArray keyBytes(const QString &key)
{
    static const QHash<QString, QByteArray> keys = {
        {QStringLiteral("enter"), QByteArray("\r")},
        {QStringLiteral("backspace"), QByteArray("\x7f")},
        {QStringLiteral("tab"), QByteArray("\t")},
        {QStringLiteral("escape"), QByteArray("\x1b")},
        {QStringLiteral("up"), QByteArray("\x1b[A")},
        {QStringLiteral("down"), QByteArray("\x1b[B")},
        {QStringLiteral("right"), QByteArray("\x1b[C")},
        {QStringLiteral("left"), QByteArray("\x1b[D")},
        {QStringLiteral("home"), QByteArray("\x1b[H")},
        {QStringLiteral("end"), QByteArray("\x1b[F")},
        {QStringLiteral("delete"), QByteArray("\x1b[3~")},
        {QStringLiteral("ctrl-a"), QByteArray("\x01")},
        {QStringLiteral("ctrl-c"), QByteArray("\x03")},
        {QStringLiteral("ctrl-d"), QByteArray("\x04")},
        {QStringLiteral("ctrl-e"), QByteArray("\x05")},
        {QStringLiteral("ctrl-k"), QByteArray("\x0b")},
        {QStringLiteral("ctrl-l"), QByteArray("\x0c")},
        {QStringLiteral("ctrl-u"), QByteArray("\x15")},
        {QStringLiteral("ctrl-w"), QByteArray("\x17")},
        {QStringLiteral("ctrl-z"), QByteArray("\x1a")},
    };
    return keys.value(key);
}

// First numeric CSI parameter, or the fallback when it is empty or not a number.
int csiParam(const QString &params, int fallback)
{
    bool ok = false;
    const int value = params.section(QLatin1Char(';'), 0, 0).toInt(&ok);
    return ok ? value : fallback;
}

} // namespace

TerminalSession::TerminalSession(QObject *parent)
    : QObject(parent)
{
}

TerminalSession::~TerminalSession()
{
    stop();
}

QString TerminalSession::output() const
{
    QString text = m_lines.join(QLatin1Char('\n'));
    if (!m_lines.isEmpty())
        text.append(QLatin1Char('\n'));
    text.append(m_line);
    return text;
}

bool TerminalSession::isRunning() const
{
    return m_masterFd >= 0;
}

void TerminalSession::start(int columns, int rows)
{
    if (isRunning()) {
        resize(columns, rows);
        return;
    }

    struct winsize ws = makeWinSize(columns, rows);
    int master = -1;
    const pid_t pid = forkpty(&master, nullptr, nullptr, &ws);
    if (pid < 0) {
        qWarning("TerminalSession: forkpty failed: %s", std::strerror(errno));
        return;
    }

    if (pid == 0) {
        // Child: drop every descriptor inherited from the compositor session
        // (Wayland, DRM, D-Bus, ...) so the shell only sees its terminal.
        for (int fd = 3; fd < 4096; ++fd)
            ::close(fd);
        // Become the user's login shell on the pseudo-terminal.
        const char *home = std::getenv("HOME");
        if (home && *home && chdir(home) != 0) {
            // Keep the inherited working directory if the home directory is unavailable.
        }
        setenv("TERM", "xterm-256color", 1);
        setenv("COLORTERM", "truecolor", 1);
        const char *shell = std::getenv("SHELL");
        if (!shell || !*shell)
            shell = "/bin/bash";
        execl(shell, shell, "-l", static_cast<char *>(nullptr));
        _exit(127);
    }

    m_masterFd = master;
    m_pid = pid;
    m_notifier = new QSocketNotifier(m_masterFd, QSocketNotifier::Read, this);
    connect(m_notifier, &QSocketNotifier::activated, this, &TerminalSession::onReadable);
    emit runningChanged();
}

void TerminalSession::stop()
{
    if (!isRunning() && m_pid <= 0)
        return;

    if (m_notifier) {
        m_notifier->setEnabled(false);
        m_notifier->deleteLater();
        m_notifier = nullptr;
    }
    if (m_masterFd >= 0) {
        ::close(m_masterFd);
        m_masterFd = -1;
    }
    if (m_pid > 0) {
        ::kill(m_pid, SIGHUP);
        int status = 0;
        bool reaped = false;
        for (int i = 0; i < 20 && !reaped; ++i) {
            reaped = waitpid(m_pid, &status, WNOHANG) == m_pid;
            if (!reaped)
                usleep(50000);
        }
        if (!reaped) {
            ::kill(m_pid, SIGKILL);
            waitpid(m_pid, &status, 0);
        }
        m_pid = -1;
    }
    emit runningChanged();
}

void TerminalSession::resize(int columns, int rows)
{
    if (m_masterFd < 0)
        return;
    struct winsize ws = makeWinSize(columns, rows);
    ioctl(m_masterFd, TIOCSWINSZ, &ws);
}

void TerminalSession::sendText(const QString &text)
{
    writeBytes(text.toUtf8());
}

void TerminalSession::sendKey(const QString &key)
{
    writeBytes(keyBytes(key));
}

void TerminalSession::writeBytes(const QByteArray &bytes)
{
    if (m_masterFd < 0 || bytes.isEmpty())
        return;
    qsizetype offset = 0;
    while (offset < bytes.size()) {
        const ssize_t written = ::write(m_masterFd, bytes.constData() + offset,
                                        static_cast<size_t>(bytes.size() - offset));
        if (written < 0) {
            if (errno == EINTR)
                continue;
            break;
        }
        offset += written;
    }
}

void TerminalSession::onReadable()
{
    char buffer[4096];
    const ssize_t count = ::read(m_masterFd, buffer, sizeof buffer);
    if (count < 0 && (errno == EINTR || errno == EAGAIN))
        return;
    if (count <= 0) {
        // EIO: the shell exited (for example `exit` or Ctrl+D at the prompt).
        feed(QStringLiteral("\r\n[shell exited]\r\n"));
        stop();
        emit outputChanged();
        return;
    }
    feed(m_decoder(QByteArrayView(buffer, static_cast<qsizetype>(count))));
    emit outputChanged();
}

void TerminalSession::feed(const QString &text)
{
    for (const QChar ch : text) {
        switch (m_parse) {
        case Parse::Normal:
            if (ch == QChar(0x1b))
                m_parse = Parse::Escape;
            else if (ch.unicode() < 0x20 || ch.unicode() == 0x7f)
                handleControl(ch);
            else
                putChar(ch);
            break;
        case Parse::Escape:
            if (ch == QLatin1Char('[')) {
                m_parse = Parse::Csi;
                m_csiParams.clear();
            } else if (ch == QLatin1Char(']')) {
                m_parse = Parse::Osc;
            } else if (ch == QLatin1Char('(') || ch == QLatin1Char(')')) {
                m_parse = Parse::Charset;
            } else {
                m_parse = Parse::Normal;
            }
            break;
        case Parse::Csi:
            if (ch.unicode() >= 0x40 && ch.unicode() <= 0x7e) {
                handleCsi(ch);
                m_parse = Parse::Normal;
            } else {
                m_csiParams.append(ch);
            }
            break;
        case Parse::Osc:
            if (ch.unicode() == 0x07)
                m_parse = Parse::Normal;
            else if (ch == QChar(0x1b))
                m_parse = Parse::OscEscape;
            break;
        case Parse::OscEscape:
        case Parse::Charset:
            m_parse = Parse::Normal;
            break;
        }
    }
}

void TerminalSession::handleControl(QChar ch)
{
    switch (ch.unicode()) {
    case '\n':
        newLine();
        break;
    case '\r':
        m_cursor = 0;
        break;
    case '\b':
    case 0x7f:
        if (m_cursor > 0)
            --m_cursor;
        break;
    case '\t': {
        const int spaces = 8 - (m_cursor % 8);
        for (int i = 0; i < spaces; ++i)
            putChar(QLatin1Char(' '));
        break;
    }
    default:
        break; // BEL and other C0 controls are ignored
    }
}

void TerminalSession::handleCsi(QChar finalChar)
{
    const QString &params = m_csiParams;
    switch (finalChar.unicode()) {
    case 'K':
        eraseLine(csiParam(params, 0));
        break;
    case 'J':
        eraseDisplay(csiParam(params, 0));
        break;
    case 'C':
        m_cursor += qMax(1, csiParam(params, 1));
        break;
    case 'D':
        m_cursor = qMax(0, m_cursor - qMax(1, csiParam(params, 1)));
        break;
    case 'G':
        m_cursor = qMax(0, qMax(1, csiParam(params, 1)) - 1);
        break;
    default:
        break; // colours (m), cursor positioning, modes and the like are not rendered
    }
}

void TerminalSession::putChar(QChar ch)
{
    if (m_cursor > m_line.size())
        m_line.append(QString(m_cursor - m_line.size(), QLatin1Char(' ')));
    if (m_cursor < m_line.size())
        m_line[m_cursor] = ch;
    else
        m_line.append(ch);
    ++m_cursor;
}

void TerminalSession::newLine()
{
    m_lines.append(m_line);
    m_line.clear();
    m_cursor = 0;
    if (m_lines.size() > kMaxLines)
        m_lines.removeFirst();
}

void TerminalSession::eraseLine(int mode)
{
    switch (mode) {
    case 0: // cursor to end of line
        if (m_cursor < m_line.size())
            m_line.truncate(m_cursor);
        break;
    case 1: // start of line to cursor
        for (int i = 0; i < qMin(m_cursor, m_line.size()); ++i)
            m_line[i] = QLatin1Char(' ');
        break;
    case 2: // whole line
        m_line.clear();
        break;
    default:
        break;
    }
}

void TerminalSession::eraseDisplay(int mode)
{
    if (mode == 2 || mode == 3) {
        m_lines.clear();
        m_line.clear();
        m_cursor = 0;
    } else if (mode == 0 && m_cursor < m_line.size()) {
        m_line.truncate(m_cursor);
    }
}
