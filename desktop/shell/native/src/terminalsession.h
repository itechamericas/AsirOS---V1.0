#pragma once

#include <QObject>
#include <QString>
#include <QStringDecoder>
#include <QStringList>
#include <QVector>
#include <QtQml/qqmlregistration.h>

#include <sys/types.h>

class QSocketNotifier;

// A real login shell (the user's $SHELL, or /bin/bash) running on a
// pseudo-terminal with a 2D VT100/xterm screen buffer (primary + alternate
// screen, cursor addressing, scrolling regions, insert/delete lines & chars,
// and erase operations) so full-screen TUI apps like vim, nano, less, and
// htop render cleanly.
class TerminalSession : public QObject
{
    Q_OBJECT
    // AsirDesktop.qml and ShellRoot.qml create it as `TerminalSession { }`: without QML_ELEMENT the
    // shell's QML fails to load and the session shows only a black screen.
    QML_ELEMENT
    Q_PROPERTY(QString output READ output NOTIFY outputChanged)
    Q_PROPERTY(bool running READ isRunning NOTIFY runningChanged)
    Q_PROPERTY(bool alternateScreen READ isAlternateScreen NOTIFY outputChanged)

public:
    explicit TerminalSession(QObject *parent = nullptr);
    ~TerminalSession() override;

    QString output() const;
    bool isRunning() const;
    bool isAlternateScreen() const;

    Q_INVOKABLE void start(int columns = 100, int rows = 28);
    Q_INVOKABLE void stop();
    Q_INVOKABLE void resize(int columns, int rows);
    Q_INVOKABLE void sendText(const QString &text);
    Q_INVOKABLE void sendKey(const QString &key);

signals:
    void outputChanged();
    void runningChanged();

private:
    enum class Parse {
        Normal,
        Escape,
        Csi,
        Osc,
        OscEscape,
        StringSkip,       // DCS / SOS / PM / APC terminated by ST (ESC \)
        StringSkipEscape,
        Charset
    };

    struct Screen {
        int cols = 100;
        int rows = 28;
        int row = 0;
        int col = 0;
        bool pendingWrap = false;
        int scrollTop = 0;
        int scrollBottom = 27;
        int savedRow = 0;
        int savedCol = 0;
        QVector<QString> grid;
        QStringList scrollback;

        void reset(int c, int r, bool clearScrollback = false);
        void resizeGrid(int c, int r);
        void clearAll();
        void clearRow(int r);
        void scrollUpRegion(int count, bool saveToScrollback);
        void scrollDownRegion(int count);
    };

    Screen &scr() { return m_useAlt ? m_alt : m_primary; }
    const Screen &scr() const { return m_useAlt ? m_alt : m_primary; }

    void onReadable();
    void feed(const QString &text);
    void handleControl(QChar ch);
    void handleEscape(QChar ch);
    void handleCsi(QChar finalChar);
    void handleDecPrivateMode(const QString &params, bool enable);
    void putChar(QChar ch);
    void lineFeed();
    void reverseIndex();
    void eraseLine(int mode);
    void eraseDisplay(int mode);
    void insertChars(int count);
    void deleteChars(int count);
    void eraseChars(int count);
    void insertLines(int count);
    void deleteLines(int count);
    void enterAltScreen(bool saveCursor);
    void leaveAltScreen(bool restoreCursor);
    void writeBytes(const QByteArray &bytes);

    int m_masterFd = -1;
    pid_t m_pid = -1;
    QSocketNotifier *m_notifier = nullptr;
    QStringDecoder m_decoder{QStringDecoder::Utf8};
    Parse m_parse = Parse::Normal;
    QString m_csiParams;
    Screen m_primary;
    Screen m_alt;
    bool m_useAlt = false;
};
