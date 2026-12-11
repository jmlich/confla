import QtQuick 2.0
import QtTest 1.0
import "qrc:/qml/functions.js" as F

// The search page matches a query against title, speakers, room and track of a talk.
TestCase {
    name: "Search"

    function test_searchText() {
        compare(F.searchText("Otvorený svet ŽLUŤOUČKÝ kůň"), "otvoreny svet zlutoucky kun");
        compare(F.searchText("Łódź Øresund Æ"), "lodz oresund æ");
        compare(F.searchText(""), "");
    }

    function test_matchesSearch_data() {
        var talk = F.searchText(["Otvorený svet smart hodiniek", "Jozef Mlich, Erin Kalousková", "AW1.120",
                                 "AW1.120 (Robotics)", "Robotics and Simulation"].join("\n"));
        return [
            { tag: "title without accents", text: talk, query: "otvoreny", expected: true },
            { tag: "title with accents", text: talk, query: "Otvorený SVET", expected: true },
            { tag: "speaker", text: talk, query: "kalouskova", expected: true },
            { tag: "room", text: talk, query: "aw1.120", expected: true },
            { tag: "track", text: talk, query: "simulation", expected: true },
            { tag: "words in any order", text: talk, query: "hodiniek  mlich", expected: true },
            { tag: "all words must match", text: talk, query: "hodiniek wayland", expected: false },
            { tag: "no match", text: talk, query: "wayland", expected: false },
            { tag: "spaces only", text: talk, query: "   ", expected: true },
        ];
    }

    function test_matchesSearch(data) {
        compare(F.matchesSearch(data.text, data.query), data.expected);
    }
}
