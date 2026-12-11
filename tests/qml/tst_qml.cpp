#include <QJSEngine>
#include <QJSValue>
#include <QQmlEngine>
#include <QtQuickTest>

// Gives the QML tests the folder with the schedule samples and, optionally, a folder with downloaded schedules.
static QJSValue testResources(QQmlEngine* engine, QJSEngine* scriptEngine)
{
    Q_UNUSED(engine)
    QJSValue resources = scriptEngine->newObject();
    resources.setProperty("flavor", QStringLiteral(FLAVOR));
    resources.setProperty("dataDir", QStringLiteral(TEST_DATA_DIR));
    resources.setProperty("scheduleDir", QString::fromLocal8Bit(qgetenv("CONFLA_SCHEDULE_DIR")));
    return resources;
}

int main(int argc, char** argv)
{
    // Data.qml reads the samples with XMLHttpRequest
    qputenv("QML_XHR_ALLOW_FILE_READ", "1");
    qmlRegisterSingletonType("confla.tests", 1, 0, "TestResources", testResources);
    return quick_test_main(argc, argv, "confla", QUICK_TEST_SOURCE_DIR);
}
