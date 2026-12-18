// AsirOS 1.0 — window title bars for KWin (KDecoration3 plugin "org.asiros.decoration").
//
// A slim, frosted title bar with macOS-style "traffic light" buttons on the left: close (red),
// minimize (amber) and maximize (green). The glyphs appear when the pointer is over the group,
// and the lights turn grey on inactive windows. The colours follow the active Fusion theme live:
// the shell writes them to ~/.config/kdeglobals ([WM], via `asiros-system colors/`), and this
// plugin watches that file. Light by design: plain QPainter drawing, one shared shadow image,
// and the compositor's blur behind the translucent bar.
#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButton>
#include <KDecoration3/DecorationButtonGroup>
#include <KDecoration3/DecorationSettings>
#include <KDecoration3/DecorationShadow>
#include <KPluginFactory>

#include <QFile>
#include <QFileSystemWatcher>
#include <QPainter>
#include <QPainterPath>
#include <QPointer>
#include <QSettings>
#include <QStandardPaths>

#include <memory>

namespace Asir
{

// Title-bar colours from kdeglobals [WM], shared by every decoration and reloaded on change.
class Palette : public QObject
{
    Q_OBJECT
public:
    static Palette *instance()
    {
        static Palette palette;
        return &palette;
    }
    QColor background(bool active) const { return active ? m_activeBg : m_inactiveBg; }
    QColor foreground(bool active) const { return active ? m_activeFg : m_inactiveFg; }
    bool dark() const { return m_activeBg.lightnessF() < 0.5; }

Q_SIGNALS:
    void changed();

private:
    Palette()
    {
        const QString dir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
        m_path = dir + QStringLiteral("/kdeglobals");
        // The shell replaces the file atomically, which a file watch alone would lose: watch the
        // directory too and re-arm the file watch after each change.
        m_watcher.addPath(dir);
        if (QFile::exists(m_path)) {
            m_watcher.addPath(m_path);
        }
        connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &Palette::reload);
        connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &Palette::reload);
        load();
    }

    static QColor color(const QSettings &cfg, const char *key, const QColor &fallback)
    {
        const QStringList rgb = cfg.value(QLatin1String(key)).toStringList();
        if (rgb.size() < 3) {
            return fallback;
        }
        return QColor(rgb.at(0).toInt(), rgb.at(1).toInt(), rgb.at(2).toInt());
    }

    void load()
    {
        QSettings cfg(m_path, QSettings::IniFormat);
        cfg.beginGroup(QStringLiteral("WM"));
        m_activeBg = color(cfg, "activeBackground", QColor(11, 17, 30));
        m_activeFg = color(cfg, "activeForeground", QColor(248, 250, 252));
        m_inactiveBg = color(cfg, "inactiveBackground", m_activeBg);
        m_inactiveFg = color(cfg, "inactiveForeground", QColor(148, 156, 170));
    }

    void reload()
    {
        if (QFile::exists(m_path) && !m_watcher.files().contains(m_path)) {
            m_watcher.addPath(m_path);
        }
        const QColor before[4] = {m_activeBg, m_activeFg, m_inactiveBg, m_inactiveFg};
        load();
        if (before[0] != m_activeBg || before[1] != m_activeFg || before[2] != m_inactiveBg || before[3] != m_inactiveFg) {
            Q_EMIT changed();
        }
    }

    QString m_path;
    QFileSystemWatcher m_watcher;
    QColor m_activeBg, m_activeFg, m_inactiveBg, m_inactiveFg;
};

class Decoration;

class Button : public KDecoration3::DecorationButton
{
    Q_OBJECT
public:
    Button(KDecoration3::DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent)
        : KDecoration3::DecorationButton(type, decoration, parent)
    {
        setGeometry(QRectF(0, 0, kSize, kSize));
    }
    static constexpr qreal kSize = 22;      // click target
    static constexpr qreal kLight = 13;     // visible circle
    void paint(QPainter *painter, const QRectF &repaintArea) override;
};

class Decoration : public KDecoration3::Decoration
{
    Q_OBJECT
public:
    explicit Decoration(QObject *parent = nullptr, const QVariantList &args = QVariantList())
        : KDecoration3::Decoration(parent, args)
    {
    }

    bool init() override
    {
        auto *w = window();
        m_buttons = new KDecoration3::DecorationButtonGroup(this);
        m_buttons->setSpacing(0);
        const KDecoration3::DecorationButtonType types[] = {KDecoration3::DecorationButtonType::Close,
                                                            KDecoration3::DecorationButtonType::Minimize,
                                                            KDecoration3::DecorationButtonType::Maximize};
        for (auto type : types) {
            auto *b = new Button(type, this, m_buttons);
            m_buttons->addButton(b);
            connect(b, &KDecoration3::DecorationButton::hoveredChanged, this, &Decoration::updateHover);
            m_list.append(b);
        }
        connect(b(0), &KDecoration3::DecorationButton::clicked, this, &Decoration::requestClose);
        connect(b(1), &KDecoration3::DecorationButton::clicked, this, &Decoration::requestMinimize);
        connect(b(2), &KDecoration3::DecorationButton::clicked, this, [this](Qt::MouseButton button) {
            requestToggleMaximization(button);
        });

        auto relayout = [this]() { updateLayout(); };
        connect(w, &KDecoration3::DecoratedWindow::widthChanged, this, relayout);
        connect(w, &KDecoration3::DecoratedWindow::maximizedChanged, this, relayout);
        connect(w, &KDecoration3::DecoratedWindow::closeableChanged, this, relayout);
        connect(w, &KDecoration3::DecoratedWindow::minimizeableChanged, this, relayout);
        connect(w, &KDecoration3::DecoratedWindow::maximizeableChanged, this, relayout);
        connect(w, &KDecoration3::DecoratedWindow::activeChanged, this, [this]() { repaintAll(); });
        connect(w, &KDecoration3::DecoratedWindow::captionChanged, this, [this]() { repaintAll(); });
        connect(settings().get(), &KDecoration3::DecorationSettings::reconfigured, this, relayout);
        connect(Palette::instance(), &Palette::changed, this, [this]() { repaintAll(); });

        setShadow(sharedShadow());
        updateLayout();
        return true;
    }

    void paint(QPainter *painter, const QRectF &repaintArea) override
    {
        auto *w = window();
        const bool active = w->isActive();
        const qreal width = w->width();
        const qreal h = kTitleHeight;
        const qreal r = radius();
        const bool glass = settings()->isAlphaChannelSupported();

        QColor bg = Palette::instance()->background(active);
        bg.setAlphaF(glass ? (active ? 0.86 : 0.78) : 1.0);
        QPainterPath bar;
        bar.addRoundedRect(QRectF(0, 0, width, h + r), r, r);
        QPainterPath clip;
        clip.addRect(QRectF(0, 0, width, h));
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        painter->setPen(Qt::NoPen);
        painter->fillPath(bar.intersected(clip), bg);

        QColor line = Palette::instance()->foreground(true);
        line.setAlphaF(0.08);
        painter->fillRect(QRectF(0, h - 1, width, 1), line);

        // Title, centred on the window as on macOS, kept clear of the buttons.
        const qreal reserve = m_buttons->geometry().right() + 12;
        const QRectF titleRect(reserve, 0, width - 2 * reserve, h);
        if (titleRect.width() > 24) {
            QFont font = settings()->font();
            font.setWeight(QFont::DemiBold);
            painter->setFont(font);
            painter->setPen(Palette::instance()->foreground(active));
            const QString text = painter->fontMetrics().elidedText(w->caption(), Qt::ElideRight, int(titleRect.width()));
            painter->drawText(titleRect, Qt::AlignCenter, text);
        }
        painter->restore();

        m_buttons->paint(painter, repaintArea);
    }

    bool groupHovered() const { return m_groupHovered; }

private:
    static constexpr qreal kTitleHeight = 36;

    Button *b(int i) const { return m_list.at(i); }
    qreal radius() const { return window()->isMaximized() ? 0 : 10; }

    void updateHover()
    {
        bool any = false;
        for (auto *button : m_list) {
            any = any || button->isHovered();
        }
        if (any != m_groupHovered) {
            m_groupHovered = any;
            for (auto *button : m_list) {
                button->update();
            }
        }
    }

    void repaintAll()
    {
        update();
        for (auto *button : m_list) {
            button->update();
        }
    }

    void updateLayout()
    {
        auto *w = window();
        const bool maximized = w->isMaximized();
        b(0)->setVisible(w->isCloseable());
        b(1)->setVisible(w->isMinimizeable());
        b(2)->setVisible(w->isMaximizeable());
        setBorders(QMarginsF(0, kTitleHeight, 0, 0));
        setResizeOnlyBorders(maximized ? QMarginsF() : QMarginsF(6, 6, 6, 6));
        setTitleBar(QRectF(0, 0, w->width(), kTitleHeight));
#if ASIR_HAVE_BORDER_RADIUS
        setBorderRadius(KDecoration3::BorderRadius(radius()));   // KWin 6.4+: round the window too
#endif
        setOpaque(!settings()->isAlphaChannelSupported());
        setBlurRegion(QRegion(0, 0, int(w->width()), int(kTitleHeight)));
        m_buttons->setPos(QPointF(10, (kTitleHeight - Button::kSize) / 2));
        update();
    }

    static std::shared_ptr<KDecoration3::DecorationShadow> sharedShadow()
    {
        static std::shared_ptr<KDecoration3::DecorationShadow> shadow;
        if (shadow) {
            return shadow;
        }
        // A soft drop shadow built from stacked translucent rounded rectangles: no blur pass.
        const int s = 40;           // shadow reach
        const int core = 2 * 10 + 1; // window corner radius * 2 + 1
        QImage image(2 * s + core, 2 * s + core, QImage::Format_ARGB32_Premultiplied);
        image.fill(Qt::transparent);
        QPainter p(&image);
        p.setRenderHint(QPainter::Antialiasing);
        p.setPen(Qt::NoPen);
        for (int i = s; i >= 0; --i) {
            const qreal t = 1.0 - qreal(i) / s;
            p.setBrush(QColor(0, 0, 0, int(2 + 5 * t * t)));
            p.drawRoundedRect(QRectF(s - i, s - i + 8 * t, core + 2 * i, core + 2 * i - 4 * t), 10 + i, 10 + i);
        }
        p.end();
        shadow = std::make_shared<KDecoration3::DecorationShadow>();
        shadow->setShadow(image);
        shadow->setPadding(QMarginsF(s, s, s, s));
        shadow->setInnerShadowRect(QRectF(s, s, core, core));
        return shadow;
    }

    KDecoration3::DecorationButtonGroup *m_buttons = nullptr;
    QList<Button *> m_list;
    bool m_groupHovered = false;
};

void Button::paint(QPainter *painter, const QRectF &)
{
    if (!isVisible()) {
        return;
    }
    auto *deco = qobject_cast<Decoration *>(decoration());
    const bool active = deco && deco->window()->isActive();
    const bool glyphs = deco && deco->groupHovered();

    QColor color;
    switch (type()) {
    case KDecoration3::DecorationButtonType::Close:
        color = QColor(0xFF, 0x5F, 0x57);
        break;
    case KDecoration3::DecorationButtonType::Minimize:
        color = QColor(0xFE, 0xBC, 0x2E);
        break;
    default:
        color = QColor(0x28, 0xC8, 0x40);
        break;
    }
    if (!active && !glyphs) {
        color = Palette::instance()->dark() ? QColor(255, 255, 255, 50) : QColor(0, 0, 0, 45);
    }
    if (isPressed()) {
        color = color.darker(125);
    }

    const QPointF c = geometry().center();
    const qreal d = kLight;
    const QRectF light(c.x() - d / 2, c.y() - d / 2, d, d);
    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(QPen(color.darker(118), 0.8));
    painter->setBrush(color);
    painter->drawEllipse(light);

    if (glyphs) {
        QPen pen(QColor(0, 0, 0, 150), 1.4);
        pen.setCapStyle(Qt::RoundCap);
        painter->setPen(pen);
        const qreal g = d * 0.24;   // glyph half-size
        switch (type()) {
        case KDecoration3::DecorationButtonType::Close:
            painter->drawLine(QPointF(c.x() - g, c.y() - g), QPointF(c.x() + g, c.y() + g));
            painter->drawLine(QPointF(c.x() + g, c.y() - g), QPointF(c.x() - g, c.y() + g));
            break;
        case KDecoration3::DecorationButtonType::Minimize:
            painter->drawLine(QPointF(c.x() - g * 1.2, c.y()), QPointF(c.x() + g * 1.2, c.y()));
            break;
        default: {
            // Two corner arrows, as on macOS's green button.
            painter->setPen(Qt::NoPen);
            painter->setBrush(QColor(0, 0, 0, 150));
            const qreal a = g * 1.25;
            QPolygonF tl({QPointF(c.x() - a, c.y() - a), QPointF(c.x() + a * 0.35, c.y() - a), QPointF(c.x() - a, c.y() + a * 0.35)});
            QPolygonF br({QPointF(c.x() + a, c.y() + a), QPointF(c.x() - a * 0.35, c.y() + a), QPointF(c.x() + a, c.y() - a * 0.35)});
            painter->drawPolygon(tl);
            painter->drawPolygon(br);
            break;
        }
        }
    }
    painter->restore();
}

} // namespace Asir

K_PLUGIN_FACTORY_WITH_JSON(AsirDecorationFactory, "asiros.json", registerPlugin<Asir::Decoration>();)

#include "asirdecoration.moc"
