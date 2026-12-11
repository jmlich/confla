import QtQuick 2.0
import "components/platform"
import "functions.js" as F

PagePL {
    id: page
    //% "Talk"
    title: qsTrId("event-detail-title")

    property alias um: usersModel;
    //    property alias title: header.title
    property alias talkName: talkNameLabel.text
    property string description

    property string startDay;
    property string startTime
    property string endTime
    property alias room: roomLabel.text
    property alias roomColor: tagsLabelBackground.color
    property alias tags: tagsLabel.text;

    property bool inFavorites: false;

    property string session_id;
    property int eventEnd
    property string talkUrl
    property string feedbackUrl
    property var links: []
    // c3nav indoor navigation, or a map, from the rooms of the Giggity menu
    readonly property string roomLocation: (dataSource.data !== undefined)
        ? F.roomLocation(dataSource.data.rooms, dataSource.data.c3nav_base, room) : ""
    property int currentTime: Math.floor(new Date().getTime() / 1000)

    signal addToFavorites(string session_id);
    signal removeFromFavorites(string session_id);


    ListModel {
        id: usersModel;
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: currentTime = Math.floor(new Date().getTime() / 1000)
    }

    function linkTitle(link) {
        if (link.title !== "") {
            return link.title
        }
        if (link.type === "slides") {
            //% "Slides"
            return qsTrId("event-link-slides")
        }
        return link.url
    }


    Column {
        id: column

        width: page.width
        spacing: styler.themePaddingMedium


        //            PageHeader {
        //                id: header;
        //                title: "event"
        //            }

        Text {
            id: talkNameLabel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: styler.themePaddingMedium;
            //                font.family: Theme.fontFamilyHeading
            font.pixelSize: styler.themeFontSizeLarge
            color: styler.themePrimaryColor
            wrapMode: Text.WordWrap

        }

        Text {
            id: timeLabel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: styler.themePaddingMedium;
            color: styler.themeSecondaryColor
            font.pixelSize: styler.themeFontSizeSmall
            text: startTime + " - " + endTime

        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: styler.themePaddingMedium;
            height: Math.max(roomLabel.height, roomButton.visible ? roomButton.height : 0)

            Text {
                id: roomLabel
                anchors.left: parent.left
                anchors.right: roomButton.left
                anchors.verticalCenter: parent.verticalCenter
                color: styler.themeSecondaryColor
                font.pixelSize: styler.themeFontSizeSmall
            }

            IconButtonPL {
                id: roomButton
                objectName: "roomNavigateButton"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: page.roomLocation !== ""
                iconName: styler.iconMyPosition
                iconHeight: styler.themeIconSizeSmall
                onClicked: Qt.openUrlExternally(page.roomLocation)
            }
        }




        Repeater {
            model: usersModel;
            delegate: Item {
                id: usersDelegate
                width: parent.width

                height: Math.max(avatarImage.height, nameLabel.paintedHeight + companyLabel.paintedHeight + positionLabel.paintedHeight + 2*styler.themePaddingMedium) + bioLabel.paintedHeight + 3 * styler.themePaddingMedium

                Image {
                    id: dummyImage;
                    z: avatarImage.z -1;
                    anchors.fill: avatarImage;
                    source: "qrc:/qml/images/blank_boy.png"
                    visible: avatarImage.status !== Image.Ready;
                    width: avatarImage.width;
                    height: avatarImage.height
                }

                Image {
                    id: avatarImage;
                    z: usersDelegate.z+2
                    anchors.left: parent.left
                    anchors.top: parent.top;
                    source: model.avatar;
                    width: 1.5 * dpix;
                    height: 1.5 * dpiy;
                    sourceSize.width: width
                    sourceSize.height: height
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    anchors.margins: styler.themePaddingMedium;

                }

                Text {
                    id: nameLabel
                    anchors.top: parent.top;
                    anchors.left: avatarImage.right
                    anchors.right: parent.right
                    anchors.margins: styler.themePaddingMedium;

                    text: model.name
                    color: styler.themePrimaryColor
                    font.pixelSize: styler.themeFontSizeLarge
                    wrapMode: Text.WordWrap

                }

                Text {
                    id: companyLabel
                    anchors.left: avatarImage.right
                    anchors.top: nameLabel.bottom
                    anchors.right: parent.right
                    anchors.margins: styler.themePaddingMedium;
                    text: model.company
                    color: styler.themeSecondaryColor
                    font.pixelSize: styler.themeFontSizeSmall
                    wrapMode: Text.WordWrap

                }
                Text {
                    id: positionLabel
                    anchors.right: parent.right
                    anchors.margins: styler.themePaddingMedium;
                    anchors.top: companyLabel.bottom
                    anchors.left: avatarImage.right
                    text: model.position
                    color: styler.themeSecondaryColor
                    font.pixelSize: styler.themeFontSizeSmall
                    wrapMode: Text.WordWrap

                }
                Text {
                    id: bioLabel
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: (avatarImage.height > nameLabel.paintedHeight + companyLabel.paintedHeight + positionLabel.paintedHeight)
                                 ? avatarImage.bottom : positionLabel.bottom
                    anchors.margins: styler.themePaddingMedium;
                    text: "<style>a { color: " + styler.themeHighlightColor + "; }</style>" + F.richText(model.bio)
                    color: styler.themeSecondaryColor
                    font.pixelSize: styler.themeFontSizeSmall
                    wrapMode: Text.WordWrap
                    textFormat: Text.RichText
                    onLinkActivated: Qt.openUrlExternally(link)
                }
            }
        }

        Rectangle {
            id: tagsLabelBackground
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: styler.themePaddingMedium;
            height: tagsLabel.paintedHeight + tagsLabel.anchors.topMargin + tagsLabel.anchors.bottomMargin
            color: styler.themeHighlightColor
            visible: tagsLabel.text !== ""
            z: tagsLabel.z -1;
            Text {
                id: tagsLabel;
                anchors.fill: tagsLabelBackground
                anchors.margins: styler.themePaddingSmall
                font.pixelSize: styler.themeFontSizeSmall
                color: F.textColorOn(tagsLabelBackground.color)
                wrapMode: Text.WordWrap
                textFormat: Text.RichText;
            }
        }

        Text {
            id: descriptionLabel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: styler.themePaddingMedium;
            font.pixelSize: styler.themeFontSizeSmall
            color: styler.themeSecondaryColor
            wrapMode: Text.WordWrap
            textFormat: Text.RichText;
            // linkColor does not work with RichText
            text: "<style>a { color: " + styler.themeHighlightColor + "; }</style>" + F.richText(page.description)
            onLinkActivated: Qt.openUrlExternally(link)

        }
        ButtonPL {
            anchors.horizontalCenter: parent.horizontalCenter
            text: inFavorites ?
                      //% "Remove from favorites"
                      qsTrId("remove-from-favorites")
                    :
                      //% "Add to favorites"
                      qsTrId("add-to-favorites")
            onClicked: {
                if (inFavorites) {
                    removeFromFavorites(session_id);
                    inFavorites = false;
                } else {
                    addToFavorites(session_id);
                    inFavorites = true;
                }
            }
        }

        ButtonPL {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: (feedbackUrl !== "" || conferenceDetailPage.feedback_url !== '') && eventEnd <= currentTime

            //% "Leave your feedback here"
            text: qsTrId("open-feedback-form")
            onClicked: {
                if (feedbackUrl !== "") {
                    Qt.openUrlExternally(feedbackUrl)
                    return
                }
                var link = conferenceDetailPage.feedback_url;
                link = link.replace(/\{url_id\}/, conferenceDetailPage.url_id)
                link = link.replace(/\{session_id\}/, session_id)
                Qt.openUrlExternally( link )
            }
        }

        SectionHeader {
            id: linksHeader
            //% "Links"
            text: qsTrId("section-header-links")
            visible: talkUrl !== "" || links.length > 0
        }

        ListItemPL {
            id: talkUrlItem
            contentHeight: talkUrlText.paintedHeight + styler.themePaddingLarge
            visible: talkUrl !== ""
            Text {
                id: talkUrlText
                x: styler.themePaddingLarge
                width: parent.width - 2 * styler.themePaddingLarge
                //% "Talk web page"
                text: qsTrId("event-talk-web-page")
                anchors.verticalCenter: parent.verticalCenter
                color: talkUrlItem.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor
                wrapMode: Text.Wrap
                font.pixelSize: styler.themeFontSizeMedium
            }
            onClicked: Qt.openUrlExternally(talkUrl)
        }

        Repeater {
            model: links
            delegate: ListItemPL {
                id: linkDelegate
                contentHeight: linkDelegateText.paintedHeight + styler.themePaddingLarge
                Text {
                    id: linkDelegateText
                    x: styler.themePaddingLarge
                    width: parent.width - 2 * styler.themePaddingLarge
                    text: linkTitle(modelData)
                    anchors.verticalCenter: parent.verticalCenter
                    color: linkDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor
                    wrapMode: Text.Wrap
                    font.pixelSize: styler.themeFontSizeMedium
                }
                onClicked: Qt.openUrlExternally(modelData.url)
            }
        }

    }
}
