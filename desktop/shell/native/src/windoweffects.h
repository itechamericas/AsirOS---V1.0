#pragma once

#include <QObject>
#include <QRectF>
#include <QWindow>
#include <QtQml/qqmlregistration.h>

// Compositor effects for the ADE shell's own surfaces (top bar, dock, pop-ups).
// KWin blurs whatever lies behind the given rounded rectangle of a window, the
// same frosted glass Plasma panels use; the QML side only draws the tint.
class WindowEffects : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit WindowEffects(QObject *parent = nullptr);

    // rect is in the window's own coordinates; an empty rect blurs the whole window.
    Q_INVOKABLE void setBlur(QWindow *window, const QRectF &rect, qreal radius, bool enabled = true);

    // Whether the compositor will actually blur behind surfaces. KWin turns its
    // blur effect off on software rendering, and the shell then draws its
    // pop-ups near-opaque so the windows behind them do not show through.
    Q_INVOKABLE bool blurAvailable() const;
};
