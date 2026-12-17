#pragma once

#include <QObject>
#include <QStringDecoder>
#include <QStringList>
#include <QString>
#include <QtQml/qqmlregistration.h>

#include <sys/types.h>

class QSocketNotifier;

// A real Ubuntu login shell (the user's $SHELL, or /bin/bash) running on a
// pseudo-terminal. Output is decoded into plain text (a small VT subset:
// newlines, carriage returns, backspace, tabs, erase-line/erase-display and
// cursor moves; SGR colours and other escape sequences are dropped).
class TerminalSession : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString output READ output NOTIFY outputChanged)
    Q_PROPERTY(bool running READ isRunning NOTIFY runningChanged)

public:
    explicit TerminalSession(QObject *parent = nullptr);
    ~TerminalSession() override;

    QString output() const;
    bool isRunning() const;

    Q_INVOKABLE void start(int columns = 100, int rows = 28);
    Q_INVOKABLE void stop();
    Q_INVOKABLE void resize(int columns, int rows);
    Q_INVOKABLE void sendText(const QString &text);
    Q_INVOKABLE void sendKey(const QString &key);

signals:
    void outputChanged();
    void runningChanged();

private:
    enum class Parse { Normal, Escape, Csi, Osc, OscEscape, Charset };

    void onReadable();
    void feed(const QString &text);
    void handleControl(QChar ch);
    void handleCsi(QChar finalChar);
    void putChar(QChar ch);
    void newLine();
    void eraseLine(int mode);
    void eraseDisplay(int mode);
    void writeBytes(const QByteArray &bytes);

    int m_masterFd = -1;
    pid_t m_pid = -1;
    QSocketNotifier *m_notifier = nullptr;
    QStringDecoder m_decoder{QStringDecoder::Utf8};
    Parse m_parse = Parse::Normal;
    QString m_csiParams;
    QStringList m_lines;
    QString m_line;
    int m_cursor = 0;
};
