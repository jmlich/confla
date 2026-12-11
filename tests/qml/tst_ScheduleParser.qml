import QtQuick 2.0
import QtTest 1.0
import confla.tests 1.0
import "qrc:/qml"

// Parses samples of the schedule formats in the Giggity menu, cut from the real schedules in tests/data.
// CMakeLists.txt runs the test in America/New_York: times with a time zone must not depend on the phone.
Item {
    id: root

    Data {
        id: dataSource
    }

    TestCase {
        name: "ScheduleParser"

        function readFile(name) {
            var result = { done: false, text: "", xml: null }
            var http = new XMLHttpRequest()
            http.open("GET", "file://" + TestResources.dataDir + "/" + name, true)
            http.onreadystatechange = function() {
                if (http.readyState === 4) {
                    result.text = http.responseText
                    result.xml = http.responseXML
                    result.done = true
                }
            }
            http.send()
            tryVerify(function() { return result.done }, 5000)
            return result
        }

        function parse(name) {
            var file = readFile(name)
            return JSON.parse(dataSource.parseSchedule(file.text, file.xml))
        }

        function sessionByTitle(data, title) {
            for (var i = 0; i < data.sessions.length; i++) {
                if (data.sessions[i].title === title) {
                    return data.sessions[i]
                }
            }
            fail("no session " + title)
        }

        function userById(data, id) {
            for (var i = 0; i < data.users.length; i++) {
                if (data.users[i].username === id) {
                    return data.users[i]
                }
            }
            fail("no user " + id)
        }

        // pentabarf from FOSDEM: <date> with the time zone, HTML abstract, biographies in a separate list
        function test_fosdem() {
            var data = parse("fosdem-2026.xml")
            compare(data.days, [1769846400, 1769932800])
            compare(data.sessions.length, 16)
            compare(data.room_order, ["Janson", "K.1.105 (La Fontaine)", "H.1301 (Cornil)", "AW1.120"])
            var welcome = sessionByTitle(data, "Welcome to FOSDEM 2026")
            compare(welcome.event_start, 1769848200)
            compare(welcome.event_end, 1769848200 + 20 * 60)
            compare(welcome.start, "09:30")
            compare(welcome.track, "Main Track")
            compare(welcome.tags, ["Main Track"])
            compare(welcome.description, "<p>FOSDEM welcome and opening talk.</p>")
            // FOSDEM tracks have no colors
            compare(welcome.room_color, dataSource.paletteColor("Main Track"))
            compare(welcome.speakers, ["2", "1324"])
            compare(userById(data, "1324").name, "Richard \"RichiH\" Hartmann")
            verify(userById(data, "1324").bio.indexOf("Richard \"RichiH\" Hartmann is the Director") >= 0)
        }

        // FOSDEM: talk page, feedback form, slides in <attachments>, video and chat in <links>
        function test_fosdem_links() {
            var data = parse("fosdem-2026.xml")
            var welcome = sessionByTitle(data, "Welcome to FOSDEM 2026")
            compare(welcome.url, "https://fosdem.org/2026/schedule/event/SFKNTZ-welcome_to_fosdem_2026/")
            compare(welcome.feedback_url, "https://pretalx.fosdem.org/fosdem-2026/talk/SFKNTZ/feedback/")
            compare(welcome.links.length, 3)
            compare(welcome.links[0].title, "Talk slides")
            compare(welcome.links[0].type, "slides")
            compare(welcome.links[0].url, "https://fosdem.org/2026/events/attachments/SFKNTZ-welcome_to_fosdem_2026/"
                    + "slides/266646/2026-01-3_k4oppqv.pdf")
            compare(welcome.links[1], { "title": "Video recording (AV1/WebM)", "type": "",
                        "url": "https://video.fosdem.org/2026/janson/SFKNTZ-welcome_to_fosdem_2026.av1.webm" })
            compare(welcome.links[2].url, "https://chat.fosdem.org/#/room/#2026-janson:fosdem.org")
            // an empty <attachments>
            compare(sessionByTitle(data, "FOSS in times of war, scarcity and (adversarial) AI").links, [])
        }

        // frab from the CCC: an empty <feedback_url />, a related link
        function test_ccc_links() {
            var data = parse("40c3.xml")
            var talk = sessionByTitle(data, "They Can't Stop the Signal")
            compare(talk.url, "https://events.ccc.de/congress/2026/hub/event/they-cant-stop-the-signal/")
            compare(talk.feedback_url, "")
            compare(talk.links, [{ "title": "Distributed Denial of Secrets", "url": "https://ddosecrets.org/",
                                   "type": "" }])
        }

        // pretalx: a feedback form for every talk
        function test_pretalx_feedback() {
            var data = parse("opencamp-2026.xml")
            var opening = sessionByTitle(data, "Otvorenie konferencie")
            compare(opening.feedback_url, "https://pretalx.opencamp.sk/bratislava-opencamp-2026/talk/F9X9QS/feedback/")
            compare(opening.links, [])
        }

        // frab from the CCC: an event after midnight belongs to the day before
        function test_ccc_after_midnight() {
            var data = parse("40c3.xml")
            // the day starts at 10:30 UTC, the opening at 10:00 UTC
            compare(data.days[0], 1798365600)
            compare(sessionByTitle(data, "40C3: Opening Ceremony").event_start, 1798365600)
            compare(data.days[1], 1798434000)
            var late = sessionByTitle(data, "Zwillingswelten")
            compare(late.day, "2026-12-27")
            compare(late.event_start, 1798413300)
            compare(late.event_end, 1798413300 + 75 * 60)
            // persons without an id get their name as the id
            compare(late.speakers, ["Arne Vogelgesang"])
            compare(late.room_color, "#b69d93")
        }

        // pretalx with an empty track: no tag, so the event page hides the track box
        function test_pretalx_without_track() {
            var data = parse("opencamp-2026.xml")
            compare(data.sessions.length, 20)
            var opening = sessionByTitle(data, "Otvorenie konferencie")
            compare(opening.track, "")
            compare(opening.tags, [])
            // the same abstract and description are shown once
            compare(opening.description, "Otvorenie konferencie")
            // without a track, the color of the room
            compare(opening.room_color, dataSource.paletteColor(opening.room))
        }

        function test_joinTexts() {
            compare(dataSource.joinTexts("Short.", "Long."), "Short.\n\nLong.")
            compare(dataSource.joinTexts("Same", "Same "), "Same ")
            compare(dataSource.joinTexts("", "Long."), "Long.")
            compare(dataSource.joinTexts("Short.", ""), "Short.")
        }

        // pentabarf from DebConf
        function test_debconf() {
            var data = parse("debconf26.xml")
            verify(data.days.length > 5)
            var lunch = data.sessions[0]
            compare(lunch.title, "Lunch")
            compare(lunch.duration, "02:00")
            compare(lunch.event_end - lunch.event_start, 2 * 3600)
        }

        // SFSCON: days without start, events without <date>; the time is the local time of the phone
        function test_sfscon_without_times() {
            var data = parse("sfscon-2026.xml")
            compare(data.days[0], 1794546000)
            var checkin = sessionByTitle(data, "Check-in SFSCON 2026")
            compare(checkin.event_start, 1794576600)
            compare(checkin.room, "Check-in area")
        }

        // the fallback parser for servers that send no XML content type gives the same result as Qt
        function test_parseXml_data() {
            return [
                { tag: "fosdem", file: "fosdem-2026.xml" },
                { tag: "40c3", file: "40c3.xml" },
                { tag: "opencamp", file: "opencamp-2026.xml" },
                { tag: "debconf", file: "debconf26.xml" },
                { tag: "sfscon", file: "sfscon-2026.xml" }
            ]
        }

        function test_parseXml(data) {
            var file = readFile(data.file)
            verify(file.xml !== null)
            compare(dataSource.xmlToJSON(dataSource.parseXml(file.text)), dataSource.xmlToJSON(file.xml))
        }

        function test_xmlUnescape() {
            compare(dataSource.xmlUnescape("&lt;p&gt; &amp;amp; &quot;&apos; &#225;&#x161; &#x1F600;"),
                    "<p> &amp; \"' áš 😀")
        }

        // Indico (Linux Plumbers): UTC times, a quoted location
        function test_ics_utc() {
            var data = parse("lpc-2026.ics")
            compare(data.sessions.length, 2)
            var talk = sessionByTitle(data, "Amortizing CPU wakeup costs")
            compare(talk.event_start, 1791299100)
            compare(talk.event_end, 1791299100 + 20 * 60)
            compare(talk.room, "\"Club A\" (Prague Congress Centre)")
            compare(talk.session_id, "indico-contribution-2579@lpc.events")
            compare(talk.url, "https://lpc.events/event/20/contributions/2579/")
            compare(talk.feedback_url, "")
            compare(talk.links, [])
        }

        // pretalx iCalendar (PyCon FR): floating times are the local time of the phone
        function test_ics_floating() {
            var data = parse("pyconfr-2026.ics")
            var welcome = sessionByTitle(data, "Accueil / Welcome (Antoine Rozo)")
            compare(welcome.event_start, 1793451000)
            compare(welcome.start, "08:50")
            compare(welcome.day, "2026-10-31")
            compare(welcome.duration, "00:45")
            compare(data.days, [1793419200])
        }

        // Paris Web: VTIMEZONE before the events, VALUE=DATE-TIME, DURATION, CATEGORIES, folded lines
        function test_ics_duration() {
            var data = parse("parisweb-2026.ics")
            compare(data.sessions.length, 1)
            var talk = data.sessions[0]
            compare(talk.event_start, 1790235300)
            compare(talk.event_end, 1790235300 + 90 * 60)
            compare(talk.track, "CONFERENCE")
            compare(talk.room, "Module 3")
            verify(talk.title.indexOf("Concevoir des data-visualisations") === 0)
        }

        // Kielux: speakers in ATTENDEE, escaped commas
        function test_ics_attendees() {
            var data = parse("kielux-2026.ics")
            var talk = data.sessions[0]
            compare(talk.title, "Epyy, ein Framework für ISMS-Dokumenten-Workflow")
            compare(talk.event_start, 1789736400)
            compare(talk.speakers, ["Tomas Jakobs"])
            compare(userById(data, "Tomas Jakobs").name, "Tomas Jakobs")
        }

        function test_icsDuration() {
            compare(dataSource.icsDuration("PT180M"), 180 * 60)
            compare(dataSource.icsDuration("PT1H30M"), 90 * 60)
            compare(dataSource.icsDuration("P1D"), 86400)
            compare(dataSource.icsDuration("nonsense"), 0)
        }
    }
}
