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
    if (key.startsWith(QLatin1String("ctrl-")) && key.size() == 6) {
        const QChar c = key.at(5).toLower();
        if (c >= QLatin1Char('a') && c <= QLatin1Char('z')) {
            const char ctrl = static_cast<char>(c.unicode() - 'a' + 1);
            return QByteArray(1, ctrl);
        }
    }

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
        {QStringLiteral("insert"), QByteArray("\x1b[2~")},
        {QStringLiteral("pageup"), QByteArray("\x1b[5~")},
        {QStringLiteral("pagedown"), QByteArray("\x1b[6~")},
    };
    return keys.value(key);
}

int csiParamAt(const QString &params, int index, int fallback)
{
    const QString part = params.section(QLatin1Char(';'), index, index);
    if (part.isEmpty())
        return fallback;
    bool ok = false;
    const int value = part.toInt(&ok);
    return ok ? value : fallback;
}

QString trimTrailingSpaces(const QString &line)
{
    qsizetype end = line.size();
    while (end > 0 && line.at(end - 1) == QLatin1Char(' '))
        --end;
    return line.left(end);
}

} // namespace

void TerminalSession::Screen::reset(int c, int r, bool clearScrollback)
{
    cols = qBound(20, c, 400);
    rows = qBound(5, r, 200);
    row = 0;
    col = 0;
    pendingWrap = false;
    scrollTop = 0;
    scrollBottom = rows - 1;
    savedRow = 0;
    savedCol = 0;
    grid.fill(QString(cols, QLatin1Char(' ')), rows);
    if (clearScrollback)
        scrollback.clear();
}

void TerminalSession::Screen::resizeGrid(int c, int r)
{
    const int newCols = qBound(20, c, 400);
    const int newRows = qBound(5, r, 200);
    if (newCols == cols && newRows == rows && grid.size() == rows)
        return;

    QVector<QString> next(newRows, QString(newCols, QLatin1Char(' ')));
    const int copyRows = qMin(grid.size(), newRows);
    for (int i = 0; i < copyRows; ++i) {
        const QString &src = grid.at(i);
        const int copyCols = qMin(src.size(), newCols);
        for (int j = 0; j < copyCols; ++j)
            next[i][j] = src.at(j);
    }

    cols = newCols;
    rows = newRows;
    grid = std::move(next);
    scrollTop = 0;
    scrollBottom = rows - 1;
    row = qBound(0, row, rows - 1);
    col = qBound(0, col, cols - 1);
    pendingWrap = false;
}

void TerminalSession::Screen::clearAll()
{
    for (int i = 0; i < rows; ++i)
        grid[i].fill(QLatin1Char(' '), cols);
    pendingWrap = false;
}

void TerminalSession::Screen::clearRow(int r)
{
    if (r >= 0 && r < rows)
        grid[r].fill(QLatin1Char(' '), cols);
}

void TerminalSession::Screen::scrollUpRegion(int count, bool saveToScrollback)
{
    const int top = qBound(0, scrollTop, rows - 1);
    const int bottom = qBound(top, scrollBottom, rows - 1);
    const int height = bottom - top + 1;
    const int n = qBound(1, count, height);

    if (saveToScrollback && top == 0 && bottom == rows - 1) {
        for (int i = 0; i < n; ++i) {
            scrollback.append(trimTrailingSpaces(grid.at(i)));
            if (scrollback.size() > kMaxLines)
                scrollback.removeFirst();
        }
    }

    for (int r = top; r <= bottom - n; ++r)
        grid[r] = grid[r + n];
    for (int r = bottom - n + 1; r <= bottom; ++r)
        grid[r].fill(QLatin1Char(' '), cols);
}

void TerminalSession::Screen::scrollDownRegion(int count)
{
    const int top = qBound(0, scrollTop, rows - 1);
    const int bottom = qBound(top, scrollBottom, rows - 1);
    const int height = bottom - top + 1;
    const int n = qBound(1, count, height);

    for (int r = bottom; r >= top + n; --r)
        grid[r] = grid[r - n];
    for (int r = top; r < top + n; ++r)
        grid[r].fill(QLatin1Char(' '), cols);
}

TerminalSession::TerminalSession(QObject *parent)
    : QObject(parent)
{
    m_primary.reset(100, 28, true);
    m_alt.reset(100, 28, true);
}

TerminalSession::~TerminalSession()
{
    stop();
}

QString TerminalSession::output() const
{
    if (m_useAlt) {
        QStringList lines;
        lines.reserve(m_alt.rows);
        for (int r = 0; r < m_alt.rows; ++r)
            lines.append(trimTrailingSpaces(m_alt.grid.at(r)));
        return lines.join(QLatin1Char('\n'));
    }

    int lastRow = m_primary.row;
    for (int r = m_primary.rows - 1; r > lastRow; --r) {
        if (!trimTrailingSpaces(m_primary.grid.at(r)).isEmpty()) {
            lastRow = r;
            break;
        }
    }

    QStringList lines;
    lines.reserve(m_primary.scrollback.size() + lastRow + 1);
    lines.append(m_primary.scrollback);
    for (int r = 0; r <= lastRow && r < m_primary.rows; ++r)
        lines.append(trimTrailingSpaces(m_primary.grid.at(r)));
    return lines.join(QLatin1Char('\n'));
}

bool TerminalSession::isRunning() const
{
    return m_masterFd >= 0;
}

bool TerminalSession::isAlternateScreen() const
{
    return m_useAlt;
}

void TerminalSession::start(int columns, int rows)
{
    if (isRunning()) {
        resize(columns, rows);
        return;
    }

    m_primary.reset(columns, rows, true);
    m_alt.reset(columns, rows, true);
    m_useAlt = false;
    m_parse = Parse::Normal;
    m_csiParams.clear();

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
    m_primary.resizeGrid(columns, rows);
    m_alt.resizeGrid(columns, rows);
    if (m_masterFd >= 0) {
        struct winsize ws = makeWinSize(columns, rows);
        ioctl(m_masterFd, TIOCSWINSZ, &ws);
    }
    emit outputChanged();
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
    char buffer[8192];
    const ssize_t count = ::read(m_masterFd, buffer, sizeof buffer);
    if (count < 0 && (errno == EINTR || errno == EAGAIN))
        return;
    if (count <= 0) {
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
            handleEscape(ch);
            break;
        case Parse::Csi:
            if (ch.unicode() >= 0x40 && ch.unicode() <= 0x7e) {
                handleCsi(ch);
                m_parse = Parse::Normal;
            } else if (ch == QChar(0x1b)) {
                m_parse = Parse::Escape;
            } else if (ch.unicode() < 0x20) {
                handleControl(ch);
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
            m_parse = Parse::Normal;
            break;
        case Parse::StringSkip:
            if (ch == QChar(0x1b))
                m_parse = Parse::StringSkipEscape;
            break;
        case Parse::StringSkipEscape:
            m_parse = Parse::Normal;
            break;
        case Parse::Charset:
            m_parse = Parse::Normal;
            break;
        }
    }
}

void TerminalSession::handleControl(QChar ch)
{
    Screen &s = scr();
    switch (ch.unicode()) {
    case '\n':
    case 0x0b: // VT
    case 0x0c: // FF
        lineFeed();
        break;
    case '\r':
        s.col = 0;
        s.pendingWrap = false;
        break;
    case '\b':
        if (s.pendingWrap) {
            s.pendingWrap = false;
        } else if (s.col > 0) {
            --s.col;
        }
        break;
    case '\t': {
        s.pendingWrap = false;
        const int nextStop = ((s.col / 8) + 1) * 8;
        s.col = qMin(s.cols - 1, nextStop);
        break;
    }
    default:
        break;
    }
}

void TerminalSession::handleEscape(QChar ch)
{
    Screen &s = scr();
    switch (ch.unicode()) {
    case '[':
        m_parse = Parse::Csi;
        m_csiParams.clear();
        return;
    case ']':
        m_parse = Parse::Osc;
        return;
    case 'P': // DCS
    case 'X': // SOS
    case '^': // PM
    case '_': // APC
        m_parse = Parse::StringSkip;
        return;
    case '(':
    case ')':
    case '*':
    case '+':
    case '#':
        m_parse = Parse::Charset;
        return;
    case '7': // DECSC — save cursor
        s.savedRow = s.row;
        s.savedCol = s.col;
        break;
    case '8': // DECRC — restore cursor
        s.row = qBound(0, s.savedRow, s.rows - 1);
        s.col = qBound(0, s.savedCol, s.cols - 1);
        s.pendingWrap = false;
        break;
    case 'D': // IND — index
        lineFeed();
        break;
    case 'E': // NEL — next line
        s.col = 0;
        lineFeed();
        break;
    case 'M': // RI — reverse index
        reverseIndex();
        break;
    case 'c': // RIS — full reset
        m_useAlt = false;
        m_primary.reset(m_primary.cols, m_primary.rows, true);
        m_alt.reset(m_alt.cols, m_alt.rows, true);
        break;
    default:
        break;
    }
    m_parse = Parse::Normal;
}

void TerminalSession::handleCsi(QChar finalChar)
{
    QString params = m_csiParams;
    const bool isPrivate = params.startsWith(QLatin1Char('?'));
    if (isPrivate)
        params.remove(0, 1);

    // Strip any trailing intermediate bytes (e.g. '>' or ' ' in cursor style).
    if (params.startsWith(QLatin1Char('>')) || params.startsWith(QLatin1Char('=')))
        return;

    if (isPrivate) {
        if (finalChar == QLatin1Char('h'))
            handleDecPrivateMode(params, true);
        else if (finalChar == QLatin1Char('l'))
            handleDecPrivateMode(params, false);
        return;
    }

    Screen &s = scr();
    switch (finalChar.unicode()) {
    case 'A': // CUU — cursor up
        s.row = qMax(s.scrollTop, s.row - qMax(1, csiParamAt(params, 0, 1)));
        s.pendingWrap = false;
        break;
    case 'B': // CUD — cursor down
        s.row = qMin(s.scrollBottom, s.row + qMax(1, csiParamAt(params, 0, 1)));
        s.pendingWrap = false;
        break;
    case 'C': // CUF — cursor forward
        s.col = qMin(s.cols - 1, s.col + qMax(1, csiParamAt(params, 0, 1)));
        s.pendingWrap = false;
        break;
    case 'D': // CUB — cursor backward
        s.col = qMax(0, s.col - qMax(1, csiParamAt(params, 0, 1)));
        s.pendingWrap = false;
        break;
    case 'E': // CNL — cursor next line
        s.row = qMin(s.rows - 1, s.row + qMax(1, csiParamAt(params, 0, 1)));
        s.col = 0;
        s.pendingWrap = false;
        break;
    case 'F': // CPL — cursor previous line
        s.row = qMax(0, s.row - qMax(1, csiParamAt(params, 0, 1)));
        s.col = 0;
        s.pendingWrap = false;
        break;
    case 'G': // CHA — cursor horizontal absolute
    case '`':
        s.col = qBound(0, csiParamAt(params, 0, 1) - 1, s.cols - 1);
        s.pendingWrap = false;
        break;
    case 'd': // VPA — vertical line position absolute
        s.row = qBound(0, csiParamAt(params, 0, 1) - 1, s.rows - 1);
        s.pendingWrap = false;
        break;
    case 'H': // CUP — cursor position
    case 'f': // HVP
        s.row = qBound(0, csiParamAt(params, 0, 1) - 1, s.rows - 1);
        s.col = qBound(0, csiParamAt(params, 1, 1) - 1, s.cols - 1);
        s.pendingWrap = false;
        break;
    case 'J': // ED — erase in display
        eraseDisplay(csiParamAt(params, 0, 0));
        break;
    case 'K': // EL — erase in line
        eraseLine(csiParamAt(params, 0, 0));
        break;
    case '@': // ICH — insert blank characters
        insertChars(qMax(1, csiParamAt(params, 0, 1)));
        break;
    case 'P': // DCH — delete characters
        deleteChars(qMax(1, csiParamAt(params, 0, 1)));
        break;
    case 'X': // ECH — erase characters
        eraseChars(qMax(1, csiParamAt(params, 0, 1)));
        break;
    case 'L': // IL — insert lines
        insertLines(qMax(1, csiParamAt(params, 0, 1)));
        break;
    case 'M': // DL — delete lines
        deleteLines(qMax(1, csiParamAt(params, 0, 1)));
        break;
    case 'S': // SU — scroll up
        s.scrollUpRegion(qMax(1, csiParamAt(params, 0, 1)), !m_useAlt);
        break;
    case 'T': // SD — scroll down
        s.scrollDownRegion(qMax(1, csiParamAt(params, 0, 1)));
        break;
    case 'r': { // DECSTBM — set scrolling region
        const int top = qBound(1, csiParamAt(params, 0, 1), s.rows) - 1;
        const int bottom = qBound(1, csiParamAt(params, 1, s.rows), s.rows) - 1;
        if (top < bottom) {
            s.scrollTop = top;
            s.scrollBottom = bottom;
        } else {
            s.scrollTop = 0;
            s.scrollBottom = s.rows - 1;
        }
        s.row = 0;
        s.col = 0;
        s.pendingWrap = false;
        break;
    }
    case 's': // SCP — save cursor
        s.savedRow = s.row;
        s.savedCol = s.col;
        break;
    case 'u': // RCP — restore cursor
        s.row = qBound(0, s.savedRow, s.rows - 1);
        s.col = qBound(0, s.savedCol, s.cols - 1);
        s.pendingWrap = false;
        break;
    case 'n': { // DSR — Device Status Report
        const int mode = csiParamAt(params, 0, 0);
        if (mode == 5) {
            writeBytes(QByteArray("\x1b[0n"));
        } else if (mode == 6) {
            const QByteArray reply = QStringLiteral("\x1b[%1;%2R")
                                         .arg(s.row + 1)
                                         .arg(s.col + 1)
                                         .toLatin1();
            writeBytes(reply);
        }
        break;
    }
    case 'c': // DA — Primary Device Attributes
        if (csiParamAt(params, 0, 0) == 0)
            writeBytes(QByteArray("\x1b[?1;2c"));
        break;
    default:
        break; // SGR (m) and other non-geometry sequences
    }
}

void TerminalSession::handleDecPrivateMode(const QString &params, bool enable)
{
    const QStringList parts = params.split(QLatin1Char(';'), Qt::SkipEmptyParts);
    for (const QString &part : parts) {
        bool ok = false;
        const int mode = part.toInt(&ok);
        if (!ok)
            continue;
        if (mode == 1049) {
            if (enable)
                enterAltScreen(true);
            else
                leaveAltScreen(true);
        } else if (mode == 1047 || mode == 47) {
            if (enable)
                enterAltScreen(false);
            else
                leaveAltScreen(false);
        }
    }
}

void TerminalSession::enterAltScreen(bool saveCursor)
{
    if (saveCursor) {
        m_primary.savedRow = m_primary.row;
        m_primary.savedCol = m_primary.col;
    }
    m_useAlt = true;
    m_alt.reset(m_primary.cols, m_primary.rows, true);
}

void TerminalSession::leaveAltScreen(bool restoreCursor)
{
    m_useAlt = false;
    if (restoreCursor) {
        m_primary.row = qBound(0, m_primary.savedRow, m_primary.rows - 1);
        m_primary.col = qBound(0, m_primary.savedCol, m_primary.cols - 1);
        m_primary.pendingWrap = false;
    }
}

void TerminalSession::putChar(QChar ch)
{
    Screen &s = scr();
    if (s.pendingWrap) {
        s.col = 0;
        lineFeed();
        s.pendingWrap = false;
    }
    if (s.row >= 0 && s.row < s.rows && s.col >= 0 && s.col < s.cols)
        s.grid[s.row][s.col] = ch;
    if (s.col + 1 >= s.cols)
        s.pendingWrap = true;
    else
        ++s.col;
}

void TerminalSession::lineFeed()
{
    Screen &s = scr();
    s.pendingWrap = false;
    if (s.row == s.scrollBottom) {
        s.scrollUpRegion(1, !m_useAlt);
    } else if (s.row < s.rows - 1) {
        ++s.row;
    }
}

void TerminalSession::reverseIndex()
{
    Screen &s = scr();
    s.pendingWrap = false;
    if (s.row == s.scrollTop) {
        s.scrollDownRegion(1);
    } else if (s.row > 0) {
        --s.row;
    }
}

void TerminalSession::eraseLine(int mode)
{
    Screen &s = scr();
    s.pendingWrap = false;
    QString &line = s.grid[s.row];
    switch (mode) {
    case 0: // cursor to end of line
        for (int c = s.col; c < s.cols; ++c)
            line[c] = QLatin1Char(' ');
        break;
    case 1: // start of line to cursor (inclusive)
        for (int c = 0; c <= s.col && c < s.cols; ++c)
            line[c] = QLatin1Char(' ');
        break;
    case 2: // entire line
        line.fill(QLatin1Char(' '), s.cols);
        break;
    default:
        break;
    }
}

void TerminalSession::eraseDisplay(int mode)
{
    Screen &s = scr();
    s.pendingWrap = false;
    switch (mode) {
    case 0: // cursor to end of display
        eraseLine(0);
        for (int r = s.row + 1; r < s.rows; ++r)
            s.clearRow(r);
        break;
    case 1: // start of display to cursor
        for (int r = 0; r < s.row; ++r)
            s.clearRow(r);
        eraseLine(1);
        break;
    case 2: // entire display
        s.clearAll();
        break;
    case 3: // entire display + scrollback
        s.clearAll();
        s.scrollback.clear();
        break;
    default:
        break;
    }
}

void TerminalSession::insertChars(int count)
{
    Screen &s = scr();
    s.pendingWrap = false;
    const int n = qBound(1, count, s.cols - s.col);
    QString &line = s.grid[s.row];
    for (int c = s.cols - 1; c >= s.col + n; --c)
        line[c] = line[c - n];
    for (int c = s.col; c < s.col + n && c < s.cols; ++c)
        line[c] = QLatin1Char(' ');
}

void TerminalSession::deleteChars(int count)
{
    Screen &s = scr();
    s.pendingWrap = false;
    const int n = qBound(1, count, s.cols - s.col);
    QString &line = s.grid[s.row];
    for (int c = s.col; c < s.cols - n; ++c)
        line[c] = line[c + n];
    for (int c = s.cols - n; c < s.cols; ++c)
        line[c] = QLatin1Char(' ');
}

void TerminalSession::eraseChars(int count)
{
    Screen &s = scr();
    s.pendingWrap = false;
    const int n = qBound(1, count, s.cols - s.col);
    QString &line = s.grid[s.row];
    for (int c = s.col; c < s.col + n && c < s.cols; ++c)
        line[c] = QLatin1Char(' ');
}

void TerminalSession::insertLines(int count)
{
    Screen &s = scr();
    if (s.row < s.scrollTop || s.row > s.scrollBottom)
        return;
    const int n = qBound(1, count, s.scrollBottom - s.row + 1);
    for (int r = s.scrollBottom; r >= s.row + n; --r)
        s.grid[r] = s.grid[r - n];
    for (int r = s.row; r < s.row + n; ++r)
        s.clearRow(r);
}

void TerminalSession::deleteLines(int count)
{
    Screen &s = scr();
    if (s.row < s.scrollTop || s.row > s.scrollBottom)
        return;
    const int n = qBound(1, count, s.scrollBottom - s.row + 1);
    for (int r = s.row; r <= s.scrollBottom - n; ++r)
        s.grid[r] = s.grid[r + n];
    for (int r = s.scrollBottom - n + 1; r <= s.scrollBottom; ++r)
        s.clearRow(r);
}
