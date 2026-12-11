
#ifdef MER_EDITION_SAILFISH
#include <sailfishapp.h>
#else
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#endif
#include <QQuickView>
#include <QQuickItem>
#ifdef MER_EDITION_SAILFISH
#include <QGuiApplication>
#else
#include <QApplication>
#endif
#include <QtQml>
#include <QScreen>
#include <QIcon>
#include "filereader.h"
#include "networkaccessmanagerfactory.h"
#include "downloader.h"
#include "screenshotsteps.h"

int main(int argc, char *argv[])
{
#ifdef MER_EDITION_SAILFISH
    // Harbour does not allow libQt5Widgets
    QGuiApplication app(argc, argv);
#else
    QApplication app(argc, argv);
#endif
#ifdef UUITK_EDITION
    // a confined click may write only to the directories named after its id
    app.setOrganizationName("com.github.jmlich.harbour-confla");
    app.setApplicationName("com.github.jmlich.harbour-confla");
#else
    app.setOrganizationName("harbour-confla");
    app.setApplicationName("harbour-confla");
#endif
    app.setApplicationVersion(GIT_VERSION);
#ifdef flavor_kirigami
    // Wayland and the geoclue2 location provider find the app by its desktop file
    app.setDesktopFileName("harbour-confla");
    // the task bar icon also before the desktop file is installed, e.g. on X11
    app.setWindowIcon(QIcon(":/icons/scalable/harbour-confla.svg"));
#endif
    qDebug() << "Starting build" << GIT_VERSION << "Qt" << qVersion();


    QString tr_path(TRANSLATION_FOLDER);
    if ( !tr_path.isEmpty() ) {
        QString locale = QLocale::system().name();
        QTranslator *translator = new QTranslator();
        // the build directory has the .qm files too, so the app also runs without installing
        QString build_path = QCoreApplication::applicationDirPath();

        if ( !translator->load(QLocale(), "harbour-confla", "-", tr_path) &&
             !translator->load(QLocale(), "harbour-confla", "-", build_path) ) {
            if ( !translator->load("en_US", "harbour-confla", "-", tr_path) ) {
                qWarning() << "Cannot load translations for " << locale << " " << tr_path;
            }
        }

        app.installTranslator(translator);
    }

    NetworkAccessManagerFactory namFactory;

    qmlRegisterType<FileReader>("cz.mlich", 1, 0, "FileReader");
    qmlRegisterType<Downloader>("cz.mlich", 1, 0, "Downloader");

#ifdef MER_EDITION_SAILFISH
    QQuickView *engine = SailfishApp::createView();
    engine->engine()->setNetworkAccessManagerFactory(&namFactory);
#else
    QQmlApplicationEngine *engine = new QQmlApplicationEngine();
    engine->setNetworkAccessManagerFactory(&namFactory);
#endif

    // the tests use a menu with local schedules
    QString menuUrl = QString::fromLocal8Bit(qgetenv("CONFLA_MENU_URL"));
    if (menuUrl.isEmpty()) {
        menuUrl = "https://ggt.gaa.st/menu.json";
    }
    engine->rootContext()->setContextProperty("MENU_URL", menuUrl);

    engine->rootContext()->setContextProperty("IMAGE_CACHE_FOLDER", "file://" + QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation));

    engine->rootContext()->setContextProperty("dpix", app.primaryScreen()->logicalDotsPerInchX());
    engine->rootContext()->setContextProperty("dpiy", app.primaryScreen()->logicalDotsPerInchY());
    QQuickWindow *window = nullptr;
    QObject *rootObject = nullptr;
#ifdef MER_EDITION_SAILFISH
    engine->setSource(QUrl("qrc:/qml/main.qml"));
    engine->show();
    window = engine;
    rootObject = engine->rootObject();
#else
    engine->load(QUrl("qrc:/qml/main.qml"));
    if (!engine->rootObjects().isEmpty()) {
        rootObject = engine->rootObjects().at(0);
        window = qobject_cast<QQuickWindow*>(rootObject);
    }
#endif

    // For tests: run the screenshot steps from tests/screenshots.steps, then quit.
    const QString stepsFile = QString::fromLocal8Bit(qgetenv("CONFLA_SCREENSHOT_STEPS"));
    if (!stepsFile.isEmpty() && window && rootObject) {
        const QString outputDir = QString::fromLocal8Bit(qgetenv("CONFLA_SCREENSHOT_DIR"));
        ScreenshotSteps *steps = new ScreenshotSteps(window, rootObject, outputDir);
        if (!steps->load(stepsFile)) {
            return 1;
        }
        steps->start();
    }

    return app.exec();
}
