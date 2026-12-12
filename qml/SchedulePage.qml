import QtQuick 2.0
import "components/platform"
import "functions.js" as F


PageEmptyPL {
    id: page
    title: filter_favorites ?
               //% "Favorites"
               qsTrId("schedule-page-header-favorites") :
               dayName

    property int filter_start: 0;
    property int filter_end: filter_start + 24*3600;
    property bool filter_favorites: false;
    property string dayName;
    property int currentTime: Math.floor(new Date().getTime()/1000)
    // for tests: a fixed current time in seconds instead of the clock
    property int fixedTime: 0
    // the view the user chose for the days; favorites are always a list
    property bool showList: false
    property bool scrollToNowPending: false
    // for tests
    property alias gridView: gridView
    property alias nowLine: nowLine
    property alias listView: listView

    pageMenu: PageMenuPL {
        visible: !filter_favorites
        PageMenuItemPL {
            iconSource: listView.visible ? styler.iconGridView : styler.iconListView
            text: listView.visible ?
                      //% "Show as grid"
                      qsTrId("schedule-page-menu-grid") :
                      //% "Show as list"
                      qsTrId("schedule-page-menu-list")
            visible: !filter_favorites
            onClicked: {
                showList = !listView.visible;
                listView.visible = showList;
            }
        }
        PageMenuItemPL {
            iconSource: styler.iconSearch
            //% "Search"
            text: qsTrId("schedule-page-menu-search")
            onClicked: searchPage.searchAll()
        }
    }

    onFilter_startChanged: {
        var date = new Date(filter_start* 1000);
        dayName = F.dayOfWeek(date.getDay())
    }

    property int slot_first: filter_start;
    property int slot_last: filter_end;
    property int slot_length: 1800; // time in seconds
    // pinch or Ctrl + mouse wheel, saved in the settings
    property real zoom: 1
    property int slot_height: 0.8*dpiy*zoom;
    property int slot_width: 4*dpix*zoom;
    property int header_width: 0.8*dpix*zoom;
    property int header_font_size: Math.round(styler.themeFontSizeExtraSmall * zoom)

    property int slot_count: Math.ceil((slot_last - slot_first)/slot_length);

    property int rooms_count: 1;
    property var room_order: [];

    function roomToIndex(room_name) {
        for (var i = 0; i < roomsModel.count; i++) {
            var item = roomsModel.get(i);
            if (item.name === room_name) {
                return i;
            }
        }
        return -1;
    }

    ListModel {
        id: roomsModel;
    }

    ListModel {
        id: timeModel;
    }

    // Silica has no toolbar: the title as a Silica PageHeader shows it
    Text {
        id: silicaHeader
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: styler.themeHorizontalPageMargin
        height: styler.isSilica ? styler.themeItemSizeLarge : 0
        visible: styler.isSilica === true
        color: styler.themeHighlightColor
        font.pixelSize: styler.themeFontSizeLarge
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        text: page.title
    }

    FlickablePL {
        id: gridView
        visible: !listView.visible;
        anchors.fill: parent;
        anchors.topMargin: silicaHeader.height
        clip: true;
        contentWidth: slot_width * rooms_count + header_width;
        contentHeight: slot_height * (slot_count + 1);

        Component.onCompleted: {
            maximumFlickVelocity *= 2
        }

        Repeater {
            model: roomsModel;
            delegate: Rectangle {
                color: "transparent";
                border.color: styler.themeSecondaryColor;
                x: header_width + (index * slot_width);
                y: 0;
                // 1 pixel over the next cell and over the talks, so that two borders make one line
                height: slot_height + 1;
                width: slot_width + 1;

                Text {
                    anchors.centerIn: parent;
                    text: model.name;
                    font.pixelSize: header_font_size;
                    color: styler.themeSecondaryColor
                }
            }
        }


        Repeater {
            model: timeModel;
            delegate: Rectangle {
                color: "transparent";
                border.color: styler.themeSecondaryColor;
                x: 0;
                y: header_width + (index * slot_height);
                width: header_width + 1;
                height: slot_height + 1;
                Text {
                    anchors.centerIn: parent;
                    text: F.format_time(model.event_start);
                    font.pixelSize: header_font_size;
                    color: styler.themeSecondaryColor
                }
            }
        }

        Repeater {
            id: talkRepeater
            model: filteredEventModel
            delegate: ScheduleGridDelegate {
                x: header_width + slot_width * roomToIndex(model.room_short)
                y: slot_height * (1+((model.event_start - slot_first)/slot_length))
                width: slot_width + 1;
                height: slot_height * ((model.event_end - model.event_start)/slot_length) + 1;


                startTime: model.event_start;
                endTime: model.event_end;
                //                roomShort: model.room_short;
                roomColor:  model.room_color;
                speakers_str: model.speakers_str;
                title: model.title
                currentTimestamp: currentTime;
                inFavorites: isInFavorites(model.session_id);
                fontScale: zoom


                onClicked: {
                    //                    eventDetailPage.title = model.type;
                    eventDetailPage.talkName = model.title
                    eventDetailPage.description = model.description
                    eventDetailPage.startTime = F.format_time(model.event_start);
                    eventDetailPage.endTime = F.format_time(model.event_end);
                    eventDetailPage.startDay = model.event_day;
                    eventDetailPage.room = model.room_short;
                    eventDetailPage.roomColor = model.room_color
                    eventDetailPage.session_id = model.session_id;
                    eventDetailPage.eventEnd = parseInt(model.event_end, 10);
                    eventDetailPage.talkUrl = model.url;
                    eventDetailPage.feedbackUrl = model.feedback_url;
                    eventDetailPage.links = JSON.parse(model.links);
                    eventDetailPage.inFavorites = isInFavorites(model.session_id);
                    eventDetailPage.tags = model.tags_str;
                    eventDetailPage.um.clear()
                    var speakersArray = JSON.parse(model.speakers);
                    for (var i = 0; i < speakersArray.length; i++) {
                        var detail = dataSource.getSpeakerDetail(speakersArray[i])
                        if (detail !== undefined) {
                            eventDetailPage.um.append(detail)
                        }
                    }


                    app.pages.push(eventDetailPage);
                }

            }
        }

        Rectangle {
            id: nowLine
            visible: currentTime >= slot_first && currentTime <= slot_last
            x: 0
            y: slot_height * (1 + (currentTime - slot_first) / slot_length) - height / 2
            width: gridView.contentWidth
            height: 2
            color: styler.themeHighlightColor

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: header_width
                height: nowLabel.height + 2 * styler.themePaddingSmall
                radius: styler.themePaddingSmall
                color: styler.themeHighlightColor

                Text {
                    id: nowLabel
                    anchors.centerIn: parent
                    text: F.format_time(currentTime)
                    font.pixelSize: header_font_size
                    color: F.textColorOn(parent.color)
                }
            }
        }

        // touch: one finger flicks the grid or taps a talk, two fingers zoom; the mouse goes to the talks
        MultiPointTouchArea {
            id: touchArea
            z: 2
            width: Math.max(gridView.contentWidth, gridView.width)
            height: Math.max(gridView.contentHeight, gridView.height)
            mouseEnabled: false
            maximumTouchPoints: 2

            property int pointCount: 0
            property bool tap: false
            property real startZoom: 1
            property real startDistance: 1

            onPressed: tap = (pointCount === 0 && touchPoints.length === 1)
            onCanceled: {
                tap = false;
                if (pointCount === 2) {
                    endPinch();
                }
                pointCount = 0;
            }
            onReleased: {
                if (tap) {
                    var talk = talkAt(touchPoints[0].x, touchPoints[0].y);
                    if (talk !== null) {
                        talk.clicked();
                    }
                }
                tap = false;
            }
            onTouchUpdated: {
                if (touchPoints.length === 2) {
                    var a = touchPoints[0];
                    var b = touchPoints[1];
                    var distance = Math.max(1, Math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)));
                    if (pointCount !== 2) {
                        tap = false;
                        startZoom = zoom;
                        startDistance = distance;
                        gridView.interactive = false;
                    } else {
                        setZoom(startZoom * distance / startDistance, (a.x + b.x) / 2 - gridView.contentX,
                                (a.y + b.y) / 2 - gridView.contentY);
                    }
                } else if (pointCount === 2) {
                    endPinch();
                }
                pointCount = touchPoints.length;
            }

            function endPinch() {
                gridView.interactive = true;
                gridView.returnToBounds();
                saveZoom();
            }
        }
    }

    MouseArea {
        anchors.fill: gridView
        visible: gridView.visible
        acceptedButtons: Qt.NoButton
        onWheel: {
            if (!(wheel.modifiers & Qt.ControlModifier)) {
                wheel.accepted = false;
                return;
            }
            setZoom(zoom * Math.pow(1.1, wheel.angleDelta.y / 120), wheel.x, wheel.y);
            saveZoom();
        }
    }

    ListViewPL {
        visible: false;
        id: listView
        clip: true;
        model: filteredEventModel
        anchors.fill: parent
        anchors.topMargin: silicaHeader.height
        spacing: styler.themePaddingSmall

        Component.onCompleted: {
            maximumFlickVelocity *= 2
        }

        section.property: filter_favorites ? "event_day" : "";
        section.criteria: ViewSection.FullString;

        section.delegate: SectionHeader {
            text: section;
        }

        delegate: ScheduleDelegate {
            startTime: model.event_start;
            endTime: model.event_end;
            roomShort: model.room_short;
            roomColor:  model.room_color;
            speakers_str: model.speakers_str;
            title: model.title
            currentTimestamp: currentTime;
            inFavorites: isInFavorites(model.session_id);



            onClicked: {
                //                eventDetailPage.title = model.type;
                eventDetailPage.talkName = model.title
                eventDetailPage.description = model.description
                eventDetailPage.startTime = F.format_time(model.event_start);
                eventDetailPage.endTime = F.format_time(model.event_end);
                eventDetailPage.startDay = model.event_day;
                eventDetailPage.room = model.room;
                eventDetailPage.roomColor = model.room_color
                eventDetailPage.session_id = model.session_id;
                eventDetailPage.eventEnd = parseInt(model.event_end, 10);
                eventDetailPage.talkUrl = model.url;
                eventDetailPage.feedbackUrl = model.feedback_url;
                eventDetailPage.links = JSON.parse(model.links);
                eventDetailPage.inFavorites = isInFavorites(model.session_id);
                eventDetailPage.tags = model.tags_str;

                eventDetailPage.um.clear()
                var speakersArray = JSON.parse(model.speakers);
                for (var i = 0; i < speakersArray.length; i++) {
                    var detail = dataSource.getSpeakerDetail(speakersArray[i])
                    if (detail !== undefined) {
                        eventDetailPage.um.append(detail)
                    }
                }
                app.pages.push(eventDetailPage);
            }

        }
        //        VerticalScrollDecorator {}
    }

    // all talks of the conference, for the search page
    property alias events: eventModel

    ListModel {
        id: eventModel
    }

    ListModel {
        id: filteredEventModel
    }
    property variant favoritesModel: [];
    signal saveFavorites(variant arr);

    function updateFilter() {
        filteredEventModel.clear()

        var rooms = [];


        if (filter_favorites) {

            listView.visible = true;

            for (var i = 0; i < eventModel.count; i++) {
                var item = eventModel.get(i);

                if ( isInFavorites(item.session_id)) {
                    var idx = -1;
                    for (var j = 0; j < rooms.length; j++) {
                        if (rooms[j] === item.room_short) {
                            idx = j;
                        }
                    }
                    if (idx === -1) {
                        rooms.push(item.room_short)
                    }
                    filteredEventModel.append(item)
                }
            }

        } else { // filter according to time

            listView.visible = showList;

            slot_first = filter_end;
            slot_last = filter_start;

            for (var i = 0; i < eventModel.count; i++) {
                var item = eventModel.get(i);

                if (item.event_start >= filter_start && item.event_start < filter_end) {

                    var idx = -1;
                    for (var j = 0; j < rooms.length; j++) {
                        if (rooms[j] === item.room_short) {
                            idx = j;
                        }
                    }
                    if (idx === -1) {
                        rooms.push(item.room_short)
                    }

                    if (slot_first > item.event_start) {
                        slot_first = item.event_start;
                    }
                    if (slot_last < item.event_end) {
                        slot_last = item.event_end;
                    }
                    filteredEventModel.append(item)
                }
            }

            rooms_count = rooms.length;
            // keep the order of the schedule, rooms it does not know go last in alphabetical order
            rooms.sort(function(a, b) {
                var ia = room_order.indexOf(a);
                var ib = room_order.indexOf(b);
                if (ia === -1 && ib === -1) {
                    return (a < b) ? -1 : (a > b) ? 1 : 0;
                }
                if (ia === -1) {
                    return 1;
                }
                if (ib === -1) {
                    return -1;
                }
                return ia - ib;
            });

            roomsModel.clear();
            for (var i = 0; i < rooms.length; i++) {
                roomsModel.append({"name":rooms[i]});
            }

            timeModel.clear();
            for (var i = slot_first; i < slot_last; i += slot_length) {
                timeModel.append({"event_start": i})
            }

        }


    }



    function reload(d) {
        room_order = (d.room_order !== undefined) ? d.room_order : [];

        eventModel.clear();
        if (d.sessions !== undefined) {
            var sessions = d.sessions
            for (var i = 0; i < sessions.length; i++) {
                var item = sessions[i];
                var dayInt = new Date(parseInt(item.event_start, 10) * 1000).getDay();
                item.event_day = F.dayOfWeek(dayInt)

                var obj;
                if ((typeof item.speakers) == (typeof "")) { // this is ugly workarround - this should be object (array of strings)
                    obj = eval(item.speakers);
                } else {
                    obj = item.speakers;
                }
                item.speakers = JSON.stringify(obj);
                item.speakers_str = F.make_speakers_str(obj, d.users); // need to work with object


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

                item.event_start = parseInt(item.event_start, 10);
                item.event_end = parseInt(item.event_end, 10);
                item.search_text = F.searchText([item.title, item.speakers_str, item.room_short, item.room,
                                                 item.tags_str].join("\n"));

                eventModel.append(sessions[i])
            }
        }

        // an open schedule shows the update without going back
        updateFilter();
    }

    function reloadFavorites(f) {
        favoritesModel = f;
    }

    function isInFavorites(session_id) {
        session_id = String(session_id)

        for (var i = 0; i < favoritesModel.length; i++) {
            var item = favoritesModel[i];
            if (item === session_id) {
                return true;
            }
        }
        return false;
    }

    function addToFavorites(session_id) {
        var obj = [];
        for (var i = 0; i < favoritesModel.length; i++) {
            var item = favoritesModel[i];
            obj.push(item);
        }

        obj.push(session_id)
        favoritesModel = obj;

        saveFavorites(favoritesModel);
        updateFilter();

    }

    function removeFromFavorites(session_id) {
        var obj = [];
        var list = favoritesModel;
        for (var i = 0; i < list.length; i++) {
            var item = list[i];
            if (item !== session_id) {
                obj.push(item);
            }
        }
        favoritesModel = obj;

        saveFavorites(favoritesModel);
        updateFilter();

    }


    function talkAt(x, y) {
        for (var i = 0; i < talkRepeater.count; i++) {
            var talk = talkRepeater.itemAt(i);
            if (x >= talk.x && x < talk.x + talk.width && y >= talk.y && y < talk.y + talk.height) {
                return talk;
            }
        }
        return null;
    }

    // keeps the point x, y of the grid view in place
    function setZoom(value, x, y) {
        var newZoom = Math.max(0.5, Math.min(3, value));
        var factor = newZoom / zoom;
        var newX = (gridView.contentX + x) * factor - x;
        var newY = (gridView.contentY + y) * factor - y;
        zoom = newZoom;
        gridView.contentX = Math.max(0, Math.min(newX, gridView.contentWidth - gridView.width));
        gridView.contentY = Math.max(0, Math.min(newY, gridView.contentHeight - gridView.height));
    }

    function saveZoom() {
        dataSource.configSet("schedule_zoom", String(zoom));
    }

    Component.onCompleted: {
        var saved = parseFloat(dataSource.configGet("schedule_zoom", "1"));
        if (saved >= 0.5 && saved <= 3) {
            zoom = saved;
        }
    }

    function updateCurrentTime() {
        currentTime = (fixedTime > 0) ? fixedTime : Math.floor(new Date().getTime()/1000);
    }

    onFixedTimeChanged: updateCurrentTime()

    // as the button of a day in the conference page
    function showDay(start) {
        filter_favorites = false;
        filter_start = start;
        filter_end = start + 24 * 3600;
        updateFilter();
        scrollToNowPending = true;
    }

    // today: the current time near the top of the grid and the first talk not finished at the top of the list
    function scrollToNow() {
        updateCurrentTime();
        gridView.contentX = 0;
        gridView.contentY = 0;
        listView.positionViewAtBeginning();
        if (currentTime < filter_start || currentTime >= filter_end) {
            return;
        }
        var y = slot_height * ((currentTime - slot_first) / slot_length);
        gridView.contentY = Math.max(0, Math.min(y, gridView.contentHeight - gridView.height));
        for (var i = 0; i < filteredEventModel.count; i++) {
            if (filteredEventModel.get(i).event_end > currentTime) {
                listView.positionViewAtIndex(i, ListView.Beginning);
                return;
            }
        }
    }

    onPageStatusActive: {
        if (scrollToNowPending) {
            scrollToNowPending = false;
            scrollToNow();
        }
    }

    Timer {
        repeat: true;
        running: true;
        interval: 30000;
        onTriggered: updateCurrentTime()
    }


}




