#include <QClipboard>
#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStringList>
#include <QUrl>

class CalculatorBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QStringList history READ history NOTIFY historyChanged)

public:
    explicit CalculatorBackend(QObject *parent = nullptr) : QObject(parent) {}

    QStringList history() const { return m_history; }

    Q_INVOKABLE void record(const QString &entry)
    {
        if (entry.trimmed().isEmpty())
            return;
        m_history.prepend(entry);
        while (m_history.size() > 30)
            m_history.removeLast();
        emit historyChanged();
    }

    Q_INVOKABLE void clearHistory()
    {
        m_history.clear();
        emit historyChanged();
    }

    Q_INVOKABLE void copyResult(const QString &text)
    {
        if (auto *cb = QGuiApplication::clipboard())
            cb->setText(text);
    }

signals:
    void historyChanged();

private:
    QStringList m_history;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Calculator"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    CalculatorBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("calc"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirCalculator/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.load(url);
    return app.exec();
}

#include "main.moc"
