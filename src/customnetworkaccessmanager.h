#ifndef CUSTOMNETWORKACCESSMANAGER_H
#define CUSTOMNETWORKACCESSMANAGER_H

#include <QNetworkAccessManager>
#include <QtNetwork>

class CustomNetworkAccessManager : public QNetworkAccessManager {
    Q_OBJECT
public:
    explicit CustomNetworkAccessManager(QObject *parent = 0);

protected:
    QNetworkReply *createRequest( Operation op, const QNetworkRequest &req, QIODevice * outgoingData=0 )
    {

        QNetworkRequest new_req(req);
        new_req.setRawHeader("User-Agent", m_userAgent. toLatin1());
#if QT_VERSION < QT_VERSION_CHECK(6, 0, 0)
        // Qt 6 follows redirects by default, e.g. fosdem.org/2026 -> archive.fosdem.org/2026
        new_req.setAttribute(QNetworkRequest::FollowRedirectsAttribute, true);
#endif
        QNetworkReply *reply = QNetworkAccessManager::createRequest( op, new_req, outgoingData );
        return reply;
    }

private:
    QString m_userAgent;
};

#endif // CUSTOMNETWORKACCESSMANAGER_H

