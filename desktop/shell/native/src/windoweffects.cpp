#include "windoweffects.h"

#include <KWindowEffects>
#include <QPainterPath>
#include <QRegion>
#include <QWindow>

WindowEffects::WindowEffects(QObject *parent)
    : QObject(parent)
{
}

void WindowEffects::setBlur(QWindow *window, const QRectF &rect, qreal radius, bool enabled)
{
    if (!window)
        return;
    if (!enabled) {
        KWindowEffects::enableBlurBehind(window, false);
        return;
    }
    const QRectF area = rect.isEmpty() ? QRectF(QPointF(0, 0), window->size()) : rect;
    QPainterPath path;
    path.addRoundedRect(area, radius, radius);
    // KWin takes a region; a polygon of the rounded rectangle keeps the corners clean.
    KWindowEffects::enableBlurBehind(window, true, QRegion(path.toFillPolygon().toPolygon()));
}

bool WindowEffects::blurAvailable() const
{
    return KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind);
}
