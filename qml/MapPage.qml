import QtQuick 2.0
import "components/platform"
import QtPositioning 5.0

PageEmptyPL {
    id: page;
    //% "Places"
    title: qsTrId("map-title")

    property alias deviceLat: map.currentPositionLat
    property alias deviceLon: map.currentPositionLon
    property alias mapWidget: map;

    // the talks in the rooms of a place, from the regular expressions in the Giggity menu
    function showTalksAt(index) {
        var place = map.places.get(index);
        searchPage.searchPlace(place.name, place.pattern);
    }

    function navigateTo(index) {
        var place = map.places.get(index);
        Qt.openUrlExternally((place.location !== "") ? place.location : "geo:" + place.lat + "," + place.lon)
    }

    PinchMap {
        id: map
        anchors.top: parent.top;
        anchors.left: parent.left;
        anchors.right: parent.right;
        height: parent.height / 2;
        clip: true;
        pageActive: page.visible;

        onMapItemClicked: {
            placesList.positionViewAtIndex(map.selectedIndex, ListView.Contain);
        }
    }

    IconButtonPL {
        visible: map.currentPositionValid;
        iconName: styler.iconMyPosition
        anchors.right: map.right;
        anchors.bottom: map.bottom
        onClicked: {
            map.setCenterLatLon(map.currentPositionLat, map.currentPositionLon);
        }
    }

    ListView {
        id: placesList
        anchors.top: map.bottom;
        anchors.left: parent.left;
        anchors.right: parent.right;
        anchors.bottom: parent.bottom;
        clip: true;
        model: map.places;
        delegate: ListItemPL {
            id: delegate;
            menu: ContextMenuPL {
                ContextMenuItemPL {
                    //% "Talks here"
                    text: qsTrId("map-place-talks")
                    iconName: styler.iconSearch
                    visible: (model.pattern !== "")
                    onClicked: showTalksAt(index)
                }
                ContextMenuItemPL {
                    //% "Navigate"
                    text: qsTrId("map-place-navigate")
                    iconName: styler.iconMyPosition
                    onClicked: navigateTo(index)
                }
            }
            contentHeight: Math.max(placesDelegate.height, placesDelegateColumn.height) + 2 * styler.themePaddingSmall
            Image {
                id: placesDelegate
                anchors.left: parent.left;
                anchors.verticalCenter: parent.verticalCenter;
                anchors.margins: styler.themePaddingSmall;
                source: model.icon;
                smooth: true
                fillMode: Image.PreserveAspectFit
                width: 0.5 * dpix;
                height: 0.5 * dpiy;
            }
            Image {
                anchors.centerIn: placesDelegate;
                source: (index === map.selectedIndex) ? "./images/marker-icon-red.png" : "./images/marker-icon.png"
                visible: (placesDelegate.status !== Image.Ready)
                fillMode: Image.PreserveAspectFit
            }

            Column {
                id: placesDelegateColumn
                anchors.left: placesDelegate.right
                anchors.right: parent.right;
                anchors.rightMargin: styler.themePaddingSmall;
                anchors.verticalCenter: parent.verticalCenter;
                anchors.leftMargin: styler.themePaddingSmall;

                Text {
                    width: parent.width
                    color: delegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor
                    font.pixelSize: styler.themeFontSizeMedium
                    wrapMode: Text.Wrap;
                    text: model.name;
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    color: styler.themeSecondaryColor
                    font.pixelSize: styler.themeFontSizeSmall
                    wrapMode: Text.Wrap;
                    text: model.description;
                }
            }
            onClicked: {
                map.selectedIndex = index;
                map.setCenterLatLon(model.lat, model.lon)
            }
        }
    }

    PositionSource {
        id: positionSource
        updateInterval: 1000
        active: page.visible;
        onPositionChanged: {
            var coord = position.coordinate;
            map.currentPositionLat = coord.latitude;
            map.currentPositionLon = coord.longitude;
            map.currentPositionValid = position.latitudeValid
        }
    }

    function reload(d) {
        map.places.clear();
        map.selectedIndex = -1;
        if (d.places !== undefined) {
            var places = d.places;
            for (var i = 0; i < places.length; i++) {
                var item = places[i];
                item.pattern = "";
                item.location = "";
                map.places.append(item);
            }
        }

        if (d.rooms !== undefined) {
            // one place for each location, FOSDEM lists every room of a building, and two buildings, at the same location
            var roomPlaces = [];
            for (var i = 0; i < d.rooms.length; i++) {
                var room = d.rooms[i];
                if (room.latlon === undefined) {
                    continue;
                }
                var name = (room.show_name !== undefined) ? room.show_name : room.name;
                // names are regular expressions, e.g. AW1\.120 or H.*
                name = name.replace(/\\(.)/g, "$1").replace(/\.\*$/, "");
                var place = undefined;
                for (var j = 0; j < roomPlaces.length; j++) {
                    if (roomPlaces[j].lat === room.latlon[0] && roomPlaces[j].lon === room.latlon[1]) {
                        place = roomPlaces[j];
                        break;
                    }
                }
                if (place === undefined) {
                    roomPlaces.push({ "name": name, "pattern": room.name, "location": "", "lat": room.latlon[0], "lon": room.latlon[1] });
                    place = roomPlaces[roomPlaces.length - 1];
                } else {
                    place.pattern = place.pattern + "|" + room.name;
                    if (place.name.split(", ").indexOf(name) === -1) {
                        place.name = place.name + ", " + name;
                    }
                }
                // FOSDEM: Navigate opens the first room of the place in the c3nav indoor navigation
                if (place.location === "" && room.c3nav_slug !== undefined && d.c3nav_base) {
                    place.location = d.c3nav_base + "/l/" + room.c3nav_slug;
                }
            }
            for (var i = 0; i < roomPlaces.length; i++) {
                map.places.append({
                    "name": roomPlaces[i].name,
                    "description": roomsMatching(roomPlaces[i].pattern, d.sessions),
                    "icon": "",
                    "pattern": roomPlaces[i].pattern,
                    "location": roomPlaces[i].location,
                    "lat": roomPlaces[i].lat,
                    "lon": roomPlaces[i].lon,
                });
            }
        }

        if (map.places.count > 0) {
            var lat = 0;
            var lon = 0;
            for (var i = 0; i < map.places.count; i++) {
                lat += map.places.get(i).lat;
                lon += map.places.get(i).lon;
            }
            map.setZoomLevel(17);
            map.setCenterLatLon(lat / map.places.count, lon / map.places.count);
        }
    }

    // room names in menu.json are regular expressions, list the schedule rooms they cover
    function roomsMatching(pattern, sessions) {
        if (sessions === undefined) {
            return "";
        }
        var re = new RegExp("^(" + pattern + ")$");
        var names = [];
        for (var i = 0; i < sessions.length; i++) {
            var name = sessions[i].room;
            if (re.test(name) && names.indexOf(name) === -1) {
                names.push(name);
            }
        }
        names.sort();
        return names.join(", ");
    }


}
