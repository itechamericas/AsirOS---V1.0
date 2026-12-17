#include <QCoreApplication>
#include <QDir>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QTimer>
#include <QUrl>

class SecurityBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap security READ security NOTIFY securityChanged)
    Q_PROPERTY(QVariantMap compliance READ compliance NOTIFY securityChanged)
    Q_PROPERTY(bool available READ available NOTIFY securityChanged)

public:
    explicit SecurityBackend(QObject *parent = nullptr) : QObject(parent)
    {
        connect(&m_timer, &QTimer::timeout, this, &SecurityBackend::refresh);
        m_timer.start(4000);
        refresh();
    }

    QVariantMap security() const { return m_security; }
    QVariantMap compliance() const { return m_compliance; }
    bool available() const { return m_available; }

    Q_INVOKABLE void refresh()
    {
        QProcess proc;
        proc.start(QStringLiteral("/usr/libexec/asiros-system"), {QStringLiteral("--once")});
        if (!proc.waitForFinished(2500) || proc.exitCode() != 0) {
            m_available = false;
            emit securityChanged();
            return;
        }
        const QJsonDocument doc = QJsonDocument::fromJson(proc.readAllStandardOutput());
        if (!doc.isObject()) {
            m_available = false;
            emit securityChanged();
            return;
        }
        m_security = doc.object().value(QStringLiteral("security")).toObject().toVariantMap();
        m_compliance = doc.object().value(QStringLiteral("compliance")).toObject().toVariantMap();
        m_available = !m_security.isEmpty();
        emit securityChanged();
    }

signals:
    void securityChanged();

private:
    QVariantMap m_security;
    QVariantMap m_compliance;
    bool m_available = false;
    QTimer m_timer;
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("AsirOS"));
    app.setOrganizationDomain(QStringLiteral("asiros.org"));
    app.setApplicationName(QStringLiteral("Asir Security Center"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    SecurityBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("sec"), &backend);
    engine.addImportPath(QStringLiteral("/usr/share/asiros/qml"));
    const QString devImportPath = QDir(QCoreApplication::applicationDirPath())
        .cleanPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../../../desktop/design-system/qml"));
    engine.addImportPath(devImportPath);

    const QUrl url(QStringLiteral("qrc:/AsirSecurity/qml/Main.qml"));
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection
    );

    engine.load(url);
    return app.exec();
}

#include "main.moc"
