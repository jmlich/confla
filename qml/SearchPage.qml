import QtQuick 2.0
import "components/platform"
import "functions.js" as F

PageEmptyPL {
    id: page
    //% "Search"
    title: (placeName !== "") ? placeName : qsTrId("search-page-header")

    property alias query: searchField.text
    // the time of the schedule page, which tests can fix
    readonly property int currentTime: schedulePage.currentTime
    readonly property int resultCount: resultsModel.count
    // a regular expression of room names from the map; empty searches all rooms
    property string roomPattern: ""
    property string placeName: ""

    onPageStatusActivating: updateResults()
    onPageStatusActive: searchField.forceActiveFocus()

    SearchFieldPL {
        id: searchField
        anchors.top: parent.top
        anchors.topMargin: styler.themePaddingMedium
        width: parent.width
        //% "Title, speaker, room or track"
        placeholderText: qsTrId("search-page-placeholder")
        onTextChanged: searchTimer.restart()
        onSearch: updateResults()
    }

    // search after a short pause in typing
    Timer {
        id: searchTimer
        interval: 300
        onTriggered: updateResults()
    }

    Text {
        anchors.top: searchField.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: styler.themePaddingLarge
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: styler.themeSecondaryColor
        font.pixelSize: styler.themeFontSizeMedium
        visible: (page.roomPattern !== "" || F.searchText(page.query).trim().length >= 2) && resultsModel.count === 0
        //% "No talks found"
        text: qsTrId("search-page-no-results")
    }

    ListModel {
        id: resultsModel
    }

    ListViewPL {
        id: listView
        anchors.top: searchField.bottom
        anchors.topMargin: styler.themePaddingMedium
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        model: resultsModel
        spacing: styler.themePaddingSmall

        section.property: "event_day"
        section.criteria: ViewSection.FullString
        section.delegate: SectionHeader {
            text: section
        }

        delegate: ScheduleDelegate {
            startTime: model.event_start
            endTime: model.event_end
            roomShort: model.room_short
            roomColor: model.room_color
            speakers_str: model.speakers_str
            title: model.title
            currentTimestamp: page.currentTime
            inFavorites: schedulePage.isInFavorites(model.session_id)

            onClicked: {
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
                eventDetailPage.inFavorites = schedulePage.isInFavorites(model.session_id);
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

    function searchAll() {
        roomPattern = "";
        placeName = "";
        app.pages.push(page);
    }

    function searchPlace(name, pattern) {
        roomPattern = pattern;
        placeName = name;
        query = "";
        app.pages.push(page);
    }

    function updateResults() {
        schedulePage.updateCurrentTime();
        resultsModel.clear();
        if (roomPattern === "" && F.searchText(query).trim().length < 2) {
            return;
        }

        var room = new RegExp("^(" + roomPattern + ")$");
        var events = schedulePage.events;
        var found = [];
        for (var i = 0; i < events.count; i++) {
            var item = events.get(i);
            if ((roomPattern === "" || room.test(item.room)) && F.matchesSearch(item.search_text, query)) {
                found.push(item);
            }
        }
        found.sort(function(a, b) { return a.event_start - b.event_start; });
        for (var j = 0; j < found.length; j++) {
            resultsModel.append(found[j]);
        }
    }
}
