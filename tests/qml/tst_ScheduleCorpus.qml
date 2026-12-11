import QtQuick 2.0
import QtTest 1.0
import confla.tests 1.0
import "qrc:/qml"

// Parses every schedule in $CONFLA_SCHEDULE_DIR, for example all schedules of the Giggity menu.
// Skipped when the variable is not set.
Item {
    id: root

    Data {
        id: dataSource
    }

    TestCase {
        name: "ScheduleCorpus"

        function readFile(path) {
            var result = { done: false, text: "", xml: null }
            var http = new XMLHttpRequest()
            http.open("GET", "file://" + path, true)
            http.onreadystatechange = function() {
                if (http.readyState === 4) {
                    result.text = http.responseText
                    result.xml = http.responseXML
                    result.done = true
                }
            }
            http.send()
            tryVerify(function() { return result.done }, 20000)
            return result
        }

        function test_all() {
            if (TestResources.scheduleDir === "") {
                skip("CONFLA_SCHEDULE_DIR is not set")
            }
            var list = readFile(TestResources.scheduleDir + "/list.tsv").text.split("\n")
            var failed = []
            for (var i = 0; i < list.length; i++) {
                var id = list[i].split("\t")[0]
                if (id === "") {
                    continue
                }
                var file = readFile(TestResources.scheduleDir + "/" + id + ".data")
                var parsed = JSON.parse(dataSource.parseSchedule(file.text, file.xml))
                // without responseXML, as with a server that sends no XML content type
                var started = new Date().getTime()
                var fallback = JSON.parse(dataSource.parseSchedule(file.text, null))
                console.log("CORPUS " + id + " fallback parser " + (new Date().getTime() - started) + " ms")
                for (var key in parsed) {
                    if (key !== "sessions") {
                        compare(JSON.stringify(fallback[key]), JSON.stringify(parsed[key]), id + " " + key)
                    }
                }
                for (var s = 0; parsed.sessions !== undefined && s < parsed.sessions.length; s++) {
                    compare(JSON.stringify(fallback.sessions[s]), JSON.stringify(parsed.sessions[s]), id + " session " + s)
                }
                var sessions = parsed.sessions !== undefined ? parsed.sessions.length : 0
                var days = parsed.days !== undefined ? parsed.days.length : 0
                console.log("CORPUS " + id + " sessions=" + sessions + " days=" + days
                            + " rooms=" + (parsed.room_order !== undefined ? parsed.room_order.length : 0))
                if (sessions === 0) {
                    failed.push(id)
                }
            }
            console.log("CORPUS without sessions: " + failed.join(" "))
        }
    }
}
