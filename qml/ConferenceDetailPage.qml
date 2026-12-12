import QtQuick 2.0
import "components/platform"
import "functions.js" as F

PagePL {
    id: page
    property alias name: page.title;
    property string url_id: ""
    property string feedback_url: ""
    readonly property int linksCount: linksModel.count
    readonly property int upcomingCount: currentEvents.count
    readonly property int favoriteCount: favoriteEvents.count
    property string icon: ""

    pageMenu: PageMenuPL {
        PageMenuItemPL {
            iconSource: styler.iconSearch
            //% "Search"
            text: qsTrId("conference-page-menu-search")
            visible: (daysModel.count > 0)
            onClicked: searchPage.searchAll()
        }
    }

    Column {
        id: column

        width: page.width
        spacing: styler.themePaddingSmall

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: page.icon
            fillMode: Image.PreserveAspectFit
            height: (status === Image.Ready) ? 2 * styler.themeIconSizeLarge : 0
            width: height
            visible: (status === Image.Ready)
        }

        SectionHeader {
            //% "About"
            text: qsTrId("section-header-about")
            visible: (aboutModel.count > 0)
        }


        Repeater {
            model: aboutModel
            delegate: ListItemPL {
                id: aboutDelegate
                contentHeight: aboutDelegateText.paintedHeight + styler.themePaddingLarge;
                Text {
                    id: aboutDelegateText
                    x: styler.themePaddingLarge
                    text: model.title
                    anchors.verticalCenter: parent.verticalCenter

                    color: aboutDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor;

                    wrapMode: Text.Wrap;
                    font.pixelSize: styler.themeFontSizeMedium

                }
                onClicked: {
                    aboutPage.title = model.title;
                    aboutPage.text = model.text;
                    app.pages.push(aboutPage);
                }

            }
        }

        Repeater {
            model: venueMapModel
            delegate: ListItemPL {
                id: venueMapDelegate
                contentHeight: venueMapDelegateText.paintedHeight + styler.themePaddingLarge;
                Text {
                    id: venueMapDelegateText
                    x: styler.themePaddingLarge
                    text: model.title
                    anchors.verticalCenter: parent.verticalCenter

                    color: venueMapDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor;
                    wrapMode: Text.Wrap;
                    font.pixelSize: styler.themeFontSizeMedium

                }
                onClicked: {
                    var local_url = IMAGE_CACHE_FOLDER + "/" + filereader.getBasename(model.image)

                    photoDetailPage.addr = (filereader.file_exists(local_url)) ? local_url : model.image;

                    app.pages.push(photoDetailPage)
                }

            }
        }


        ListItemPL {
            id: mapDelegate
            contentHeight: mapDelegateText.paintedHeight + styler.themePaddingLarge;
            visible: (mapPage.mapWidget.places.count > 0)

            Text {
                id: mapDelegateText;
                x: styler.themePaddingLarge
                //% "Important Places"
                text: qsTrId("section-about-places")
                anchors.verticalCenter: parent.verticalCenter

                color: mapDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor
                wrapMode: Text.Wrap;
                //                    font.family: Theme.fontFamily
                font.pixelSize: styler.themeFontSizeMedium;

            }
            onClicked: {
                app.pages.push(mapPage)
            }

        }


        SectionHeader {
            //% "Links"
            text: qsTrId("section-header-links")
            visible: (linksModel.count > 0)
        }

        Repeater {
            model: linksModel
            delegate: ListItemPL {
                id: linkDelegate
                contentHeight: linkDelegateText.paintedHeight + styler.themePaddingLarge;
                Text {
                    id: linkDelegateText
                    x: styler.themePaddingLarge
                    width: parent.width - 2 * styler.themePaddingLarge
                    text: model.title
                    anchors.verticalCenter: parent.verticalCenter
                    color: linkDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor;
                    wrapMode: Text.Wrap;
                    font.pixelSize: styler.themeFontSizeMedium
                }
                onClicked: {
                    // venue maps open in the photo viewer, the rest in the browser
                    if (model.type.indexOf("image/") === 0) {
                        photoDetailPage.title = model.title;
                        photoDetailPage.addr = model.url;
                        app.pages.push(photoDetailPage)
                    } else {
                        Qt.openUrlExternally(model.url)
                    }
                }
            }
        }

        SectionHeader {
            //% "Schedule"
            text: qsTrId("section-header-schedule")
            visible: (daysModel.count > 0)
        }

        Repeater {
            model: daysModel
            delegate: ListItemPL {
                id: daysDelegate
                contentHeight: daysDelegateText.paintedHeight + styler.themePaddingLarge;
                Text {
                    id: daysDelegateText
                    x: styler.themePaddingLarge
                    text: name
                    anchors.verticalCenter: parent.verticalCenter

                    color: daysDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor;
                    wrapMode: Text.Wrap;
                    font.pixelSize: styler.themeFontSizeMedium

                }
                onClicked: {
                    schedulePage.showDay(parseInt(timestamp, 10));

                    app.pages.push(schedulePage)
                }

            }
        }

        ListItemPL {
            id: favoritesDelegate
            contentHeight: favoritesDelegateText.paintedHeight + styler.themePaddingLarge;
            visible: (schedulePage.favoritesModel.length > 0)
            Text {
                id: favoritesDelegateText
                x: styler.themePaddingLarge
                //% "Favorites"
                text: qsTrId("section-favorites") + " (" + schedulePage.favoritesModel.length + ")"
                anchors.verticalCenter: parent.verticalCenter
                color: favoritesDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor;
                wrapMode: Text.Wrap;
                font.pixelSize: styler.themeFontSizeMedium


            }
            onClicked: {
                schedulePage.filter_favorites = true;
                schedulePage.updateFilter();
                app.pages.push(schedulePage)
            }

        }

        ListItemPL {
            id: searchDelegate
            contentHeight: searchDelegateText.paintedHeight + styler.themePaddingLarge;
            visible: (daysModel.count > 0)
            Text {
                id: searchDelegateText
                x: styler.themePaddingLarge
                //% "Search"
                text: qsTrId("section-search")
                anchors.verticalCenter: parent.verticalCenter
                color: searchDelegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor;
                wrapMode: Text.Wrap;
                font.pixelSize: styler.themeFontSizeMedium
            }
            onClicked: searchPage.searchAll()
        }

        SectionHeader {
            //% "Upcoming favorites"
            text: qsTrId("section-header-upcoming-favorites")
            visible: (favoriteEvents.count > 0)
        }

        Repeater {
            model: favoriteEvents
            delegate: ScheduleDelegate {
                startTime: parseInt(model.event_start, 10);
                endTime: parseInt(model.event_end, 10);
                roomShort: model.room_short;
                roomColor:  model.room_color;
                speakers_str: model.speakers_str;
                title: model.title
                inFavorites: true

                onClicked: page.openTalk(model)
            }
        }

        SectionHeader {
            //% "Upcoming talks"
            text: qsTrId("section-header-upcoming-talks")
            visible: (currentEvents.count > 0)
        }

        Repeater {
            model: currentEvents;
            delegate: ScheduleDelegate {
                startTime: parseInt(model.event_start, 10);
                endTime: parseInt(model.event_end, 10);
                roomShort: model.room_short;
                roomColor:  model.room_color;
                speakers_str: model.speakers_str;
                title: model.title
                inFavorites: schedulePage.isInFavorites(model.session_id);

                onClicked: page.openTalk(model)

            }
        }


        SectionHeader {
            //% "News"
            text: qsTrId("section-header-news")
            visible: (rssModel.count > 0)
        }

        Repeater {
            id: rssRepeater
            model: rssModel
            delegate: RssItemDelegate {
                //                    img: (model.avatar !== undefined) ? model.avatar : ""
                img: model.avatar;
                title: model.title
                description: model.description
                link: model.link
                date: model.time
            }

        }



    }

    ListModel {
        id: aboutModel
    }

    ListModel {
        id: daysModel;
    }

    ListModel {
        id: rssModel;
    }

    ListModel {
        id: currentEvents
    }

    ListModel {
        id: favoriteEvents
    }

    ListModel {
        id: venueMapModel;
    }

    ListModel {
        id: linksModel
    }



    // a talk of the upcoming favorites or talks
    function openTalk(talk) {
        eventDetailPage.talkName = talk.title
        eventDetailPage.description = talk.description
        eventDetailPage.startTime = F.format_time(talk.event_start);
        eventDetailPage.endTime = F.format_time(talk.event_end);
        eventDetailPage.startDay = talk.event_day;
        eventDetailPage.room = talk.room;
        eventDetailPage.roomColor = talk.room_color
        eventDetailPage.um.clear()
        var speakersArray = JSON.parse(talk.speakers);
        for (var i = 0; i < speakersArray.length; i++) {
            var detail = dataSource.getSpeakerDetail(speakersArray[i])
            if (detail !== undefined) {
                eventDetailPage.um.append(detail)
            }
        }

        eventDetailPage.tags = talk.tags_str;
        eventDetailPage.session_id = talk.session_id;
        eventDetailPage.eventEnd = parseInt(talk.event_end, 10);
        eventDetailPage.talkUrl = talk.url;
        eventDetailPage.feedbackUrl = talk.feedback_url;
        eventDetailPage.links = JSON.parse(talk.links);
        eventDetailPage.inFavorites = schedulePage.isInFavorites(talk.session_id);
        app.pages.push(eventDetailPage);
    }

    // the fields of a session that the ListModel and ScheduleDelegate need
    function prepareTalk(item, users) {
        var dayInt = new Date(parseInt(item.event_start, 10) * 1000).getDay();
        item.event_day = F.dayOfWeek(dayInt)

        var obj;
        if ((typeof item.speakers) == (typeof "")) { // this is ugly workarround - this should be object (array of strings)
            obj = eval(item.speakers);
            item.speakers = JSON.stringify(obj);
        } else {
            obj = item.speakers;
            item.speakers = JSON.stringify(item.speakers)
        }
        item.speakers_str = F.make_speakers_str(obj, users); // need to work with object

        if ((typeof item.tags) == (typeof "")) { // this is ugly workarround - this should be object (array of strings)
            obj = eval(item.tags);
        } else {
            obj = item.tags;
        }

        item.tags_str = F.make_tags_str(obj)

        if ((typeof item.links) != (typeof "")) {
            item.links = JSON.stringify(item.links !== undefined ? item.links : []);
        }
        item.url = (item.url !== undefined) ? item.url : "";
        item.feedback_url = (item.feedback_url !== undefined) ? item.feedback_url : "";
    }

    // the next favorites, for the section above the upcoming talks
    function updateFavoriteEvents() {
        favoriteEvents.clear();
        var now = (schedulePage.fixedTime > 0) ? schedulePage.fixedTime : Math.floor(new Date().getTime()/1000);
        var talks = dataSource.upcomingFavorites(schedulePage.favoritesModel, now, 3);
        for (var i = 0; i < talks.length; i++) {
            prepareTalk(talks[i], dataSource.data.users);
            favoriteEvents.append(talks[i]);
        }
    }

    function reload(d) {
        icon = (d.icon !== undefined) ? d.icon : ""
        aboutModel.clear()
        if (d.about !== undefined) {
            var aboutArray = d.about;
            for (var i = 0; i < aboutArray.length; i++) {
                aboutModel.append(aboutArray[i])
            }
        }

        daysModel.clear();
        if (d.days !== undefined) {
            var daysArray = d.days;
            for (var i = 0; i < daysArray.length; i++) {
                var ts = parseInt(daysArray[i], 10);
                var date = new Date(ts* 1000);
                var dayName = F.dayOfWeek(date.getDay())
                daysModel.append({'timestamp': parseInt(ts, 10), 'name': dayName})
            }
        }

        linksModel.clear();
        if (d.links !== undefined) {
            for (var i = 0; i < d.links.length; i++) {
                var link = d.links[i];
                linksModel.append({
                    "url": link.url,
                    "title": (link.title !== undefined) ? link.title : link.url,
                    "type": (link.type !== undefined) ? link.type : ""
                })
            }
        }

        rssModel.clear();
        if (d.rss !== undefined) {
            var rss = d.rss;
            for (var i = 0; i < rss.length; i++) {
                rssModel.append(rss[i])
            }
        }

        currentEvents.clear();
        if (d.sessions !== undefined) {

            var now = (schedulePage.fixedTime > 0) ? schedulePage.fixedTime : Math.floor(new Date().getTime()/1000);
            var sessions = d.sessions
            var j = 0;
            for (var i = 0; i < sessions.length; i++) {
                var item = sessions[i];
                if (item.event_start > now) {
                    prepareTalk(item, d.users);
                    currentEvents.append(item)
                    j++;
                }
                if (j >= 8) {
                    break;
                }
            }
        } // endif (d.sessions !== undefined)


        venueMapModel.clear();
        if (d.venueMap !== undefined) {
            var venueMap = d.venueMap;

            for (var i = 0; i < venueMap.length; i++) {
                var item = venueMap[i]
                venueMapModel.append(item);

                var remote_url = item.image
                var local_url = IMAGE_CACHE_FOLDER + "/" + filereader.getBasename(remote_url)


                if (!filereader.file_exists(local_url)) {
                    downloader.append(remote_url, local_url)
                }


            }
        }


    }


}


