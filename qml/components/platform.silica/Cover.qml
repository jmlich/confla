/* -*- coding: utf-8-unix -*-
 *
 * Copyright (C) 2014 Osmo Salomaa, 2018 Rinigus
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

import QtQuick 2.0
import Sailfish.Silica 1.0
import "../../functions.js" as F

// Cover is Sailfish OS specific and, as a result,
// is implemented here.

CoverBackground {
    id: cover

    property bool active: status === Cover.Active
    // for tests: the time of the upcoming talks instead of now, as SchedulePage.fixedTime
    property int fixedTime: 0
    readonly property bool hasTalks: talksModel.count > 0

    // the next favorites of the open conference, or its next talks when no favorite is ahead
    function updateTalks() {
        talksModel.clear();
        var d = dataSource.data;
        if (d === undefined || d.sessions === undefined) {
            return;
        }
        var now = (fixedTime > 0) ? fixedTime : Math.floor(new Date().getTime() / 1000);
        var talks = dataSource.upcomingFavorites(dataSource.getFavorites(d.url), now, 3);
        favoritesLabel.visible = (talks.length > 0);
        if (talks.length === 0) {
            for (var i = 0; i < d.sessions.length && talks.length < 3; i++) {
                if (parseInt(d.sessions[i].event_start, 10) > now) {
                    talks.push(d.sessions[i]);
                }
            }
        }
        for (var i = 0; i < talks.length; i++) {
            var s = talks[i];
            talksModel.append({
                "time": F.format_time(s.event_start),
                "room": (s.room_short !== undefined) ? s.room_short : "",
                "title": s.title
            });
        }
        conferenceLabel.text = (d.title !== undefined) ? d.title : "";
    }

    onActiveChanged: {
        if (active) {
            updateTalks();
        }
    }
    onFixedTimeChanged: updateTalks()

    Connections {
        target: dataSource
        onDataChanged: updateTalks()
    }

    Timer {
        interval: 60000
        repeat: true
        running: cover.active
        onTriggered: updateTalks()
    }

    ListModel {
        id: talksModel
    }

    Image {
        // Background icon
        anchors.centerIn: parent
        height: width/sourceSize.width * sourceSize.height
        opacity: 0.1
        smooth: true
        source: "image://theme/icon-m-watch"
        visible: !cover.hasTalks
        width: 1.5 * parent.width
    }

    /*
     * Default cover
     */

    Label {
        // Title
        anchors.centerIn: parent
        color: Theme.primaryColor
        font.pixelSize: Theme.fontSizeLarge
        horizontalAlignment: Text.AlignHCenter
        lineHeight: 1.25
        text: "Confla"
        visible: !cover.hasTalks
    }

    /*
     * Upcoming talks of the open conference
     */

    Column {
        anchors.left: parent.left
        anchors.leftMargin: Theme.paddingLarge
        anchors.right: parent.right
        anchors.rightMargin: Theme.paddingLarge
        anchors.top: parent.top
        anchors.topMargin: Theme.paddingLarge
        spacing: Theme.paddingMedium
        visible: cover.hasTalks

        Label {
            id: conferenceLabel
            color: Theme.highlightColor
            font.pixelSize: Theme.fontSizeSmall
            maximumLineCount: 2
            truncationMode: TruncationMode.Fade
            width: parent.width
            wrapMode: Text.Wrap
        }

        Label {
            id: favoritesLabel
            color: Theme.secondaryHighlightColor
            font.pixelSize: Theme.fontSizeExtraSmall
            text: qsTrId("section-favorites")
            truncationMode: TruncationMode.Fade
            visible: false
            width: parent.width
        }

        Repeater {
            model: talksModel
            delegate: Column {
                width: parent.width

                Label {
                    color: Theme.secondaryHighlightColor
                    font.pixelSize: Theme.fontSizeExtraSmall
                    text: model.time + "  " + model.room
                    truncationMode: TruncationMode.Fade
                    width: parent.width
                }

                Label {
                    color: Theme.primaryColor
                    font.pixelSize: Theme.fontSizeExtraSmall
                    maximumLineCount: 2
                    text: model.title
                    truncationMode: TruncationMode.Fade
                    width: parent.width
                    wrapMode: Text.Wrap
                }
            }
        }
    }

//    CoverActionList {
//        enabled: app.initialized && app.conf.showNarrative && app.navigator.hasRoute
//    }
}
