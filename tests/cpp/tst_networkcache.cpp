#include <QFile>
#include <QNetworkDiskCache>
#include <QNetworkReply>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QStandardPaths>
#include <QTcpServer>
#include <QTcpSocket>
#include <QtTest>
#include "customnetworkaccessmanager.h"
#include "networkaccessmanagerfactory.h"

// A local HTTP server answers every request with the same PNG. The answer is out of date at once (max-age=0).
class NetworkCacheTest : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void qmlImageIsCachedAndXhrIsNot();
    void offlineImageComesFromCache();

private:
    void answer();

    QTcpServer m_server;
    QByteArray m_image;
    QString m_baseUrl;
    QString m_cacheDir;
    int m_requests;
};

void NetworkCacheTest::initTestCase()
{
    QStandardPaths::setTestModeEnabled(true);
    m_cacheDir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    QDir(m_cacheDir).removeRecursively();

    QFile file(QStringLiteral(IMAGE_FILE));
    QVERIFY(file.open(QIODevice::ReadOnly));
    m_image = file.readAll();

    m_requests = 0;
    QVERIFY(m_server.listen(QHostAddress::LocalHost));
    connect(&m_server, &QTcpServer::newConnection, this, &NetworkCacheTest::answer);
    m_baseUrl = QString("http://127.0.0.1:%1").arg(m_server.serverPort());
}

void NetworkCacheTest::answer()
{
    QTcpSocket *socket = m_server.nextPendingConnection();
    connect(socket, &QTcpSocket::readyRead, [this, socket]() {
        if (!socket->peek(socket->bytesAvailable()).contains("\r\n\r\n")) {
            return;
        }
        socket->readAll();
        m_requests++;
        QByteArray header = "HTTP/1.1 200 OK\r\nContent-Type: image/png\r\nCache-Control: max-age=0\r\n"
                            "Connection: close\r\nContent-Length: " + QByteArray::number(m_image.size()) + "\r\n\r\n";
        socket->write(header + m_image);
        socket->disconnectFromHost();
    });
    connect(socket, &QTcpSocket::disconnected, socket, &QObject::deleteLater);
}

void NetworkCacheTest::qmlImageIsCachedAndXhrIsNot()
{
    QQmlEngine engine;
    NetworkAccessManagerFactory namFactory;
    engine.setNetworkAccessManagerFactory(&namFactory);
    engine.rootContext()->setContextProperty("baseUrl", m_baseUrl);

    QQmlComponent component(&engine);
    component.setData("import QtQuick 2.0\n"
                      "Item {\n"
                      "    property alias imageStatus: image.status\n"
                      "    property int xhrStatus: 0\n"
                      "    Image { id: image; source: baseUrl + '/avatar.png' }\n"
                      "    Component.onCompleted: {\n"
                      "        var http = new XMLHttpRequest()\n"
                      "        http.open('GET', baseUrl + '/schedule.xml', true)\n"
                      "        http.onreadystatechange = function() {\n"
                      "            if (http.readyState == 4) {\n"
                      "                xhrStatus = http.status\n"
                      "            }\n"
                      "        }\n"
                      "        http.send()\n"
                      "    }\n"
                      "}\n", QUrl());
    QScopedPointer<QObject> item(component.create());
    QVERIFY2(item, qPrintable(component.errorString()));

    QTRY_COMPARE(item->property("xhrStatus").toInt(), 200);
    QTRY_COMPARE(item->property("imageStatus").toInt(), 1);
    QCOMPARE(m_requests, 2);

    QNetworkDiskCache diskCache;
    diskCache.setCacheDirectory(m_cacheDir);
    QTRY_VERIFY(diskCache.metaData(QUrl(m_baseUrl + "/avatar.png")).isValid());
    QVERIFY(!diskCache.metaData(QUrl(m_baseUrl + "/schedule.xml")).isValid());
}

void NetworkCacheTest::offlineImageComesFromCache()
{
    m_server.close();
    CustomNetworkAccessManager manager;

    // the QML image loader sets this attribute, XMLHttpRequest does not
    QNetworkRequest imageRequest(QUrl(m_baseUrl + "/avatar.png"));
    imageRequest.setAttribute(QNetworkRequest::HttpPipeliningAllowedAttribute, true);
    QScopedPointer<QNetworkReply> imageReply(manager.get(imageRequest));
    QTRY_VERIFY(imageReply->isFinished());
    QCOMPARE(imageReply->error(), QNetworkReply::NoError);
    QVERIFY(imageReply->attribute(QNetworkRequest::SourceIsFromCacheAttribute).toBool());
    QCOMPARE(imageReply->readAll(), m_image);

    QNetworkRequest xhrRequest(QUrl(m_baseUrl + "/avatar.png"));
    QScopedPointer<QNetworkReply> xhrReply(manager.get(xhrRequest));
    QTRY_VERIFY(xhrReply->isFinished());
    QCOMPARE(xhrReply->error(), QNetworkReply::ConnectionRefusedError);
}

QTEST_MAIN(NetworkCacheTest)
#include "tst_networkcache.moc"
