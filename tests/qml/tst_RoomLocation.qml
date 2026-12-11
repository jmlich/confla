import QtQuick 2.0
import QtTest 1.0
import "qrc:/qml/functions.js" as F

// The talk page opens the room of a talk in c3nav or on a map, as Giggity does.
TestCase {
    name: "RoomLocation"

    property var rooms: [
        { "name": "AW1\\.120", "latlon": [50.81, 4.38], "c3nav_slug": "aw1120" },
        { "name": "H.*", "show_name": "H building", "latlon": [50.81, 4.38] },
        { "name": "D105", "show_name": "D105 (floor 1)", "latlon": [49.22, 16.59] },
        { "name": "Online" }
    ]

    function test_roomLocation_data() {
        return [
            { tag: "c3nav", room: "AW1.120", base: "https://nav.fosdem.org", expected: "https://nav.fosdem.org/l/aw1120" },
            { tag: "no c3nav base", room: "AW1.120", base: "", expected: "geo:0,0?q=50.81,4.38(AW1.120)" },
            { tag: "pattern and show_name", room: "H.1301", base: "https://nav.fosdem.org",
              expected: "geo:0,0?q=50.81,4.38(H%20building%20(H.1301))" },
            { tag: "only the whole name", room: "AW1.1200", base: "https://nav.fosdem.org", expected: "" },
            { tag: "no location", room: "Online", base: "", expected: "" },
            { tag: "unknown room", room: "K.1.105", base: "", expected: "" },
            { tag: "no room", room: "", base: "", expected: "" }
        ];
    }

    function test_roomLocation(data) {
        compare(F.roomLocation(rooms, data.base, data.room), data.expected);
    }

    function test_noRooms() {
        compare(F.roomLocation(undefined, "", "D105"), "");
    }
}
