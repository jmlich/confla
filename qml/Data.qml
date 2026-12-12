import QtQuick.LocalStorage 2.0 as Sql
import QtQuick 2.0
import "functions.js" as F

Item {

    property string dbName: "confla"
    property string dbVersion: "1.0"
    property string dbDisplayName: "confla"
    property int dbEstimatedSize: 10000;

    property variant conferences;
    property variant data;
    property variant currentConference; // menu entry of the open conference, data adds the parsed schedule
    property int lastUpdate: 0
    // increase when the parser output changes, so that the cached schedules are parsed again
    property int parserVersion: 3
    property string status: "idle"

    //    property variant secondPage

    function configSet(key, value) {
//        console.log("configSet(" +key + "," + value + ")")

        var db = Sql.LocalStorage.openDatabaseSync(dbName, dbVersion, dbDisplayName, dbEstimatedSize);
        db.transaction(
                    function(tx) {
                        tx.executeSql('CREATE TABLE IF NOT EXISTS Keys(key TEXT PRIMARY KEY, value TEXT)');
                        var rs = tx.executeSql('SELECT * FROM Keys WHERE key==?', [ key ]);

                        if (rs.rows.length === 0){
                            tx.executeSql('INSERT INTO Keys VALUES(?, ?)', [ key, value ]);
                        } else {
                            tx.executeSql('UPDATE Keys SET value=? WHERE key==?', [value, key]);
                        }
                    })
    }

    function configGet(key, default_value) {
        var db = Sql.LocalStorage.openDatabaseSync(dbName, dbVersion, dbDisplayName, dbEstimatedSize);
        var result = "";
        db.transaction(
                    function(tx) {

                        tx.executeSql('CREATE TABLE IF NOT EXISTS Keys(key TEXT PRIMARY KEY, value TEXT)');
                        var rs = tx.executeSql('SELECT * FROM Keys WHERE key=?', [ key ]);
                        if (rs.rows.length === 1 && rs.rows.item(0).value.length > 0){
                            result = rs.rows.item(0).value
//                            console.log("configGet(" +key + ", " + result + ", "+ default_value +")")
                        }
                        else {
                            result = default_value;
//                            console.log("configGet(" +key + ", " + default_value +") (default)")
                        }
                    }
                    )
        return result;
    }

    function init_data() {
        conferenceListPage.showPastConferences = (configGet("show_past_conferences", "false") === "true");
        read_cache();
        check_updates();

    }

    function read_cache() {
        try {
            var json = configGet("conferences", "{}");
            conferences = JSON.parse(json);
        } catch (e) {
            console.log(e)
            console.log(json)
        }
        updateUI();
    }

    function check_updates() {
        var url = MENU_URL
        var http = new XMLHttpRequest()
        http.open("GET", url, true)
        console.log("Downloading " + url + " ...")

        http.onreadystatechange = function(){
            if (http.readyState == 4) {
                if (http.status == 200) {
                    try {
                        conferences = JSON.parse(http.responseText);
                        configSet("conferences", http.responseText)
                        updateUI();
                    } catch (e) {
                        console.log(e)
                        console.log(http.responseText);
                    }

                }
            }
        }
        http.setRequestHeader("Content-Type", "application/x-www-form-urlencoded;");
        //http.setRequestHeader("Content-length", params.length);
        http.setRequestHeader("Connection", "close");
        http.send()

    }

    function init_conference(conf_data) {
        var cached = {}
        try {
            cached = JSON.parse(configGet(conf_data['url']+"/cache",'{}'));
        } catch (e) {
            console.log("Invalid cache for " + conf_data['url'] + ": " + e)
        }
        // the menu entry is newer than the cache, e.g. room locations
        for (var key in conf_data) {
            cached[key] = conf_data[key]
        }
        data = cached
        currentConference = conf_data
        updateUIConference(data);

        var cache_version = configGet(conf_data['url']+"/version", 'INVALID_version');

        if (cached.sessions === undefined || cached.room_order === undefined || cached.parser !== parserVersion
                || parseInt(conf_data['version'], 10) !== parseInt(cache_version, 10)) {
            console.error("init_conference " + conf_data['version'] + " -> " + cache_version)

            download_conference(conf_data);
        } else {
            check_schedule(conf_data);
        }

    }

    // ETag, or Last-Modified when the server has no ETag, empty when it has neither
    function scheduleStamp(http) {
        var stamp = http.getResponseHeader("ETag");
        if (!stamp) {
            stamp = http.getResponseHeader("Last-Modified");
        }
        return stamp ? stamp : "";
    }

    // the menu version changes rarely, ask the server whether schedule.xml has changed
    function check_schedule(conf_data) {
        var url = conf_data['url'];
        console.log("Checking " + url + " ...")
        var http = new XMLHttpRequest()
        http.open("HEAD", url, true)
        http.onreadystatechange = function() {
            if (http.readyState != 4) {
                return
            }
            if (http.status != 200) {
                console.log("Cannot check " + url + ": " + http.status)
                return
            }
            var stamp = scheduleStamp(http)
            if (stamp === "" || stamp !== configGet(url + "/stamp", "")) {
                download_conference(conf_data);
            }
        }
        http.send()
    }

    // text of an element, also when it is empty or split into text and CDATA nodes
    function nodeText(node) {
        var text = ""
        for (var i = 0; i < node.childNodes.length; ++i) {
            var child = node.childNodes[i]
            if (child.nodeType === 3 || child.nodeType === 4) {
                text += child.nodeValue
            }
        }
        return text
    }

    // <links><link href="...">title</link></links> and <attachments><attachment type="slides" href="...">
    function nodeLinks(node, links) {
        for (var i = 0; i < node.childNodes.length; ++i) {
            var child = node.childNodes[i]
            if (child.nodeName !== "link" && child.nodeName !== "attachment") {
                continue
            }
            var href = nodeAttribute(child, "href")
            if (href === "") {
                continue
            }
            links.push({
                           "title": nodeText(child).trim(),
                           "url": href,
                           "type": (child.nodeName === "attachment") ? nodeAttribute(child, "type") : ""
                       })
        }
    }

    function nodeAttribute(node, name) {
        if (!node.attributes) {
            return ""
        }
        for (var a = 0; a < node.attributes.length; ++a) {
            if (node.attributes[a].nodeName === name) {
                return node.attributes[a].nodeValue
            }
        }
        return ""
    }

    // pretalx has a short abstract and a long description, often the same text; FOSDEM has only the abstract
    function joinTexts(first, second) {
        if (first.trim() === "" || first.trim() === second.trim()) {
            return second
        }
        if (second.trim() === "") {
            return first
        }
        return first + "\n\n" + second
    }

    // for schedules without track colors, e.g. FOSDEM; light enough for black text
    property var trackPalette: ["#e57373", "#64b5f6", "#81c784", "#ffb74d", "#ba68c8", "#4dd0e1", "#f06292",
        "#aed581", "#7986cb", "#ffd54f", "#4db6ac", "#a1887f"]

    // the same color for the same name, also after a schedule update
    function paletteColor(name) {
        var hash = 0
        for (var i = 0; i < name.length; i++) {
            hash = (hash * 31 + name.charCodeAt(i)) % 1000003
        }
        return trackPalette[hash % trackPalette.length]
    }

    // the color of the track, a palette color for a track without color or for the room of an event without track
    function eventColor(tracks, track, room) {
        for (var t = 0; t < tracks.length; ++t) {
            if (tracks[t].name === track && tracks[t].color !== "") {
                return tracks[t].color
            }
        }
        return paletteColor(track !== "" ? track : room)
    }

    // "00:30", "0:30" or "00:30:00" to seconds
    function durationSeconds(duration) {
        var parts = duration.split(":")
        if (parts.length < 2) {
            return 0
        }
        return parseInt(parts[0], 10) * 3600 + parseInt(parts[1], 10) * 60
    }

    // frab XML, from pretalx, pentabarf (FOSDEM, DebConf), frab (CCC), OSEM and others
    function xmlToJSON(xml) {
        var doc = xml ? xml.documentElement : null

        if (!doc) {
            console.error("Invalid XML document")
            return "{}"
        }

        var sessions = []
        var days = []
        var users = []
        var user_ids = {}
        var tracks = []
        var room_order = [] // rooms as the conference orders them in the XML
        var biographies = {} // FOSDEM lists the speakers with their biographies after the days

        for (var i = 0; i < doc.childNodes.length; ++i) {
            var dayNode = doc.childNodes[i]
            if (dayNode.nodeName === "persons") {
                for (var j = 0; j < dayNode.childNodes.length; ++j) {
                    var personNode = dayNode.childNodes[j]
                    if (personNode.nodeName !== "person") {
                        continue
                    }
                    for (var c = 0; c < personNode.childNodes.length; ++c) {
                        if (personNode.childNodes[c].nodeName === "biography") {
                            biographies[nodeAttribute(personNode, "id")] = nodeText(personNode.childNodes[c])
                        }
                    }
                }
            }
            // tracks are in <conference> or in <tracks>
            if (dayNode.nodeName === "conference" || dayNode.nodeName === "tracks") {
                for (var j = 0; j < dayNode.childNodes.length; ++j) {
                    var trackNode = dayNode.childNodes[j]
                    if (trackNode.nodeName !== "track") {
                        continue
                    }
                    var trackName = nodeAttribute(trackNode, "name")
                    if (trackName === "") {
                        trackName = nodeText(trackNode)
                    }
                    tracks.push({
                                    name: trackName,
                                    slug: nodeAttribute(trackNode, "slug"),
                                    color: nodeAttribute(trackNode, "color")
                                })
                }
            }

            if (dayNode.nodeName !== "day") {
                continue
            }

            var dayDate = nodeAttribute(dayNode, "date")
            var dayStart = nodeAttribute(dayNode, "start")
            if (dayDate === "") {
                console.log("SKIP day without date " + dayStart)
                continue
            }
            var dayStartTime
            if (dayStart !== "") {
                dayStartTime = Math.floor(new Date(dayStart).getTime() / 1000)
            } else {
                // midnight of the phone's time zone, as the events without <date>
                var dateParts = dayDate.split("-")
                dayStartTime = Math.floor(new Date(parseInt(dateParts[0], 10), parseInt(dateParts[1], 10) - 1,
                                                   parseInt(dateParts[2], 10)).getTime() / 1000)
            }
            days.push(dayStartTime)
            // the 40C3 schedule has an event before the start of its day
            var dayFirstTime = dayStartTime

            for (var j = 0; j < dayNode.childNodes.length; ++j) {
                var roomNode = dayNode.childNodes[j]
                if (roomNode.nodeName !== "room") {
                    continue
                }

                var roomName = nodeAttribute(roomNode, "name")
                if (room_order.indexOf(roomName) === -1) {
                    room_order.push(roomName)
                }

                for (var k = 0; k < roomNode.childNodes.length; ++k) {
                    var eventNode = roomNode.childNodes[k]
                    if (eventNode.nodeName !== "event") {
                        continue
                    }

                    var title = ""
                    var date = ""
                    var start = ""
                    var duration = ""
                    var abstractText = ""
                    var description = ""
                    var track = ""
                    var person_ids = []
                    var url = ""
                    var feedback_url = ""
                    var links = []
                    var session_id = nodeAttribute(eventNode, "id")

                    for (var l = 0; l < eventNode.childNodes.length; ++l) {
                        var eventChild = eventNode.childNodes[l]

                        switch (eventChild.nodeName) {
                        case "title":
                            title = nodeText(eventChild)
                            break
                        case "track":
                            track = nodeText(eventChild)
                            break
                        case "abstract":
                            abstractText = nodeText(eventChild)
                            break
                        case "description":
                            description = nodeText(eventChild)
                            break
                        case "date":
                            date = nodeText(eventChild)
                            break
                        case "start":
                            start = nodeText(eventChild)
                            break
                        case "duration":
                            duration = nodeText(eventChild)
                            break
                        case "url":
                            url = nodeText(eventChild).trim()
                            break
                        case "feedback_url":
                            feedback_url = nodeText(eventChild).trim()
                            break
                        case "links":
                        case "attachments":
                            nodeLinks(eventChild, links)
                            break
                        case "persons":
                            for (var m = 0; m < eventChild.childNodes.length; ++m) {
                                var p = eventChild.childNodes[m]
                                if (p.nodeName !== "person") {
                                    continue
                                }
                                var person_name = nodeText(p)
                                var person_id = nodeAttribute(p, "id")
                                if (person_id === "") {
                                    person_id = person_name
                                }
                                person_ids.push(person_id)
                                if (user_ids[person_id] === true) {
                                    continue
                                }
                                user_ids[person_id] = true
                                users.push({
                                               "username": person_id,
                                               "name": person_name,
                                               "avatar": nodeAttribute(p, "thumbnail"),
                                               "company": nodeAttribute(p, "organization"),
                                               "position": "",
                                               "bio": nodeAttribute(p, "bio"),
                                           })
                            }
                            break
                        }
                    }

                    // HH:MM:SS from some generators
                    start = start.substring(0, 5)
                    var event_start
                    if (date !== "") {
                        // with the time zone, also right after midnight
                        event_start = Math.floor(new Date(date).getTime() / 1000)
                    } else {
                        event_start = Math.floor(new Date(dayDate + "T" + start + ":00").getTime() / 1000)
                        // after midnight, but still in the conference day
                        if (event_start < dayStartTime) {
                            event_start += 24 * 3600
                        }
                    }
                    if (isNaN(event_start)) {
                        console.log("SKIP " + title + " invalid start " + date + " " + start)
                        continue
                    }
                    if (date !== "" && event_start < dayFirstTime) {
                        dayFirstTime = event_start
                    }
                    var event_end = event_start + durationSeconds(duration)

                    var color = eventColor(tracks, track, roomName)

                    sessions.push({
                                      "session_id": session_id,
                                      "title": title,
                                      "speakers": person_ids,
                                      "description": joinTexts(abstractText, description),
                                      "track": track,
                                      "tags": (track !== "") ? [track] : [],
                                      "start": start,
                                      "day": dayDate,
                                      "event_start": event_start,
                                      "event_end": event_end,
                                      "duration": duration,
                                      "room": roomName,
                                      "room_short": roomName,
                                      "room_color": color,
                                      "url": url,
                                      "feedback_url": feedback_url,
                                      "links": links,
                                  })
                }
            }
            days[days.length - 1] = dayFirstTime
        }

        for (var u = 0; u < users.length; ++u) {
            if (users[u].bio === "" && biographies[users[u].username] !== undefined) {
                users[u].bio = biographies[users[u].username]
            }
        }

        console.log("sessions.length: " + sessions.length)

        return JSON.stringify({
                                  "days": days,
                                  "sessions": sessions,
                                  "users": users,
                                  "tracks": tracks,
                                  "room_order": room_order,
                              })
    }

    // 20260920T090000Z is UTC, 20260920T090000 is the local time of the conference; shown in the phone's time zone
    function icsTime(value) {
        var m = value.match(/^(\d{4})(\d{2})(\d{2})(T(\d{2})(\d{2})(\d{2})?)?(Z?)$/)
        if (m === null) {
            return NaN
        }
        var year = parseInt(m[1], 10)
        var month = parseInt(m[2], 10) - 1
        var day = parseInt(m[3], 10)
        var hours = (m[5] !== undefined && m[5] !== "") ? parseInt(m[5], 10) : 0
        var minutes = (m[6] !== undefined && m[6] !== "") ? parseInt(m[6], 10) : 0
        if (m[8] === "Z") {
            return Math.floor(Date.UTC(year, month, day, hours, minutes) / 1000)
        }
        return Math.floor(new Date(year, month, day, hours, minutes).getTime() / 1000)
    }

    // PT180M, PT1H30M, P1D to seconds
    function icsDuration(value) {
        var m = value.match(/^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$/)
        if (m === null) {
            return 0
        }
        var seconds = 0
        if (m[1]) {
            seconds += parseInt(m[1], 10) * 86400
        }
        if (m[2]) {
            seconds += parseInt(m[2], 10) * 3600
        }
        if (m[3]) {
            seconds += parseInt(m[3], 10) * 60
        }
        return seconds
    }

    function icsUnescape(value) {
        return value.replace(/\\([\;,nN])/g, function(all, c) {
            return (c === "n" || c === "N") ? "\n" : c
        })
    }

    function twoDigits(n) {
        return (n < 10 ? "0" : "") + n
    }

    // iCalendar (.ics), e.g. Indico, sched.com, IETF datatracker
    function icsToJSON(text) {
        // a line that starts with a space or a tab continues the previous one
        var lines = text.replace(/\r\n/g, "\n").replace(/\n[ \t]/g, "").split("\n")

        var sessions = []
        var users = []
        var user_ids = {}
        var tracks = []
        var room_order = []
        var dayNames = []
        var days = []
        var event = null

        for (var i = 0; i < lines.length; i++) {
            var line = lines[i]
            if (line === "BEGIN:VEVENT") {
                event = { "speakers": [] }
                continue
            }
            if (event === null) {
                continue
            }
            if (line === "END:VEVENT") {
                if (event.start === undefined || isNaN(event.start)) {
                    console.log("SKIP " + event.title + " invalid start")
                    event = null
                    continue
                }
                var end = event.end
                if (end === undefined || isNaN(end)) {
                    end = event.start + (event.duration !== undefined ? event.duration : 0)
                }
                var startDate = new Date(event.start * 1000)
                var dayName = startDate.getFullYear() + "-" + twoDigits(startDate.getMonth() + 1) + "-"
                        + twoDigits(startDate.getDate())
                if (dayNames.indexOf(dayName) === -1) {
                    dayNames.push(dayName)
                    days.push(Math.floor(new Date(startDate.getFullYear(), startDate.getMonth(),
                                                  startDate.getDate()).getTime() / 1000))
                }
                var room = (event.location !== undefined) ? event.location : ""
                if (room_order.indexOf(room) === -1) {
                    room_order.push(room)
                }
                var track = (event.track !== undefined) ? event.track : ""
                if (track !== "" && tracks.filter(function(t) { return t.name === track }).length === 0) {
                    tracks.push({ "name": track, "slug": "", "color": "" })
                }
                var length = Math.floor((end - event.start) / 60)
                sessions.push({
                                  "session_id": (event.uid !== undefined) ? event.uid : ("" + sessions.length),
                                  "title": (event.title !== undefined) ? event.title : "",
                                  "speakers": event.speakers,
                                  "description": (event.description !== undefined) ? event.description : "",
                                  "track": track,
                                  "tags": (track !== "") ? [track] : [],
                                  "start": twoDigits(startDate.getHours()) + ":" + twoDigits(startDate.getMinutes()),
                                  "day": dayName,
                                  "event_start": event.start,
                                  "event_end": end,
                                  "duration": twoDigits(Math.floor(length / 60)) + ":" + twoDigits(length % 60),
                                  "room": room,
                                  "room_short": room,
                                  "room_color": eventColor(tracks, track, room),
                                  "url": (event.url !== undefined) ? event.url : "",
                                  "feedback_url": "",
                                  "links": [],
                              })
                event = null
                continue
            }

            // NAME;PARAM=VALUE;PARAM="VALUE":VALUE, a quoted parameter may contain a colon
            var m = line.match(/^([A-Za-z-]+)((?:;[^:;"]+=(?:"[^"]*"|[^:;]*))*):(.*)$/)
            if (m === null) {
                continue
            }
            var name = m[1].toUpperCase()
            var params = m[2]
            var value = m[3]
            switch (name) {
            case "UID":
                event.uid = value
                break
            case "SUMMARY":
                event.title = icsUnescape(value)
                break
            case "DESCRIPTION":
                event.description = icsUnescape(value)
                break
            case "LOCATION":
                event.location = icsUnescape(value)
                break
            case "CATEGORIES":
                event.track = icsUnescape(value).split(",")[0]
                break
            case "URL":
                event.url = value
                break
            case "DTSTART":
                event.start = icsTime(value)
                break
            case "DTEND":
                event.end = icsTime(value)
                break
            case "DURATION":
                event.duration = icsDuration(value)
                break
            case "ATTENDEE":
                var cn = params.match(/;CN=(?:"([^"]*)"|([^;:]*))/i)
                if (cn === null) {
                    break
                }
                var person = ((cn[1] !== undefined && cn[1] !== "") ? cn[1] : cn[2]).trim()
                if (person === "") {
                    break
                }
                event.speakers.push(person)
                if (user_ids[person] !== true) {
                    user_ids[person] = true
                    users.push({ "username": person, "name": person, "avatar": "", "company": "", "position": "",
                                 "bio": "" })
                }
                break
            }
        }

        // the days in order, as in the XML
        days.sort(function(a, b) { return a - b })

        console.log("sessions.length: " + sessions.length)

        return JSON.stringify({
                                  "days": days,
                                  "sessions": sessions,
                                  "users": users,
                                  "tracks": tracks,
                                  "room_order": room_order,
                              })
    }

    function xmlUnescape(text) {
        return text.replace(/&(#x[0-9a-fA-F]+|#[0-9]+|lt|gt|amp|quot|apos);/g, function(all, entity) {
            switch (entity) {
            case "lt":
                return "<"
            case "gt":
                return ">"
            case "amp":
                return "&"
            case "quot":
                return "\""
            case "apos":
                return "'"
            }
            var code = (entity.charAt(1) === "x") ? parseInt(entity.substring(2), 16) : parseInt(entity.substring(1), 10)
            if (code > 0xFFFF) {
                code -= 0x10000
                return String.fromCharCode(0xD800 + (code >> 10), 0xDC00 + (code & 0x3FF))
            }
            return String.fromCharCode(code)
        })
    }

    // Qt fills responseXML only for an XML content type, archive.fosdem.org sends application/octet-stream.
    // Gives the parts of the DOM that xmlToJSON reads.
    function parseXml(text) {
        // XML parsers normalize the line ends
        text = text.replace(/\r\n?/g, "\n")
        var documentNode = { "nodeName": "#document", "nodeType": 9, "nodeValue": null, "childNodes": [] }
        var stack = [documentNode]
        // CDATA, comment, processing instruction, doctype, end tag, start tag, text
        var tokens = /<!\[CDATA\[([\s\S]*?)\]\]>|<!--[\s\S]*?-->|<\?[\s\S]*?\?>|<!DOCTYPE[^>]*>|<\/([^\s>]+)\s*>|<([^\s>\/]+)((?:\s+[^\s=\/>]+\s*=\s*(?:"[^"]*"|'[^']*'))*)\s*(\/?)>|([^<]+)/g
        var attributeTokens = /([^\s=]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/g
        var m
        while ((m = tokens.exec(text)) !== null) {
            var parent = stack[stack.length - 1]
            if (m[1] !== undefined) {
                parent.childNodes.push({ "nodeName": "#cdata-section", "nodeType": 4, "nodeValue": m[1], "childNodes": [] })
            } else if (m[2] !== undefined) {
                if (stack.length > 1) {
                    stack.pop()
                }
            } else if (m[3] !== undefined) {
                var node = { "nodeName": m[3], "nodeType": 1, "nodeValue": null, "childNodes": [], "attributes": [] }
                var a
                attributeTokens.lastIndex = 0
                while ((a = attributeTokens.exec(m[4])) !== null) {
                    node.attributes.push({ "nodeName": a[1], "nodeValue": xmlUnescape(a[2] !== undefined ? a[2] : a[3]) })
                }
                parent.childNodes.push(node)
                if (m[5] !== "/") {
                    stack.push(node)
                }
            } else if (m[6] !== undefined) {
                parent.childNodes.push({ "nodeName": "#text", "nodeType": 3, "nodeValue": xmlUnescape(m[6]), "childNodes": [] })
            }
        }
        for (var i = 0; i < documentNode.childNodes.length; i++) {
            if (documentNode.childNodes[i].nodeType === 1) {
                documentNode.documentElement = documentNode.childNodes[i]
                break
            }
        }
        return documentNode
    }

    // the menu has frab XML and iCalendar schedules
    function parseSchedule(text, xml) {
        if (/^\s*BEGIN:VCALENDAR/.test(text)) {
            return icsToJSON(text)
        }
        if (!xml || !xml.documentElement) {
            xml = parseXml(text)
        }
        return xmlToJSON(xml)
    }


    function download_conference(conf_data) {

        var url = conf_data['url'];
        console.log("Downloading " + url + " ...")
        var http = new XMLHttpRequest()
        http.open("GET", url, true)

        status = "updating"
        http.onreadystatechange = function(){
            if (http.readyState == 4) {
                if (http.status == 200) {
                    console.log("RESPONSE " + http.status + " " + http.statusText)

                    console.log("conferenceDetailPage.url " + conferenceDetailPage.url)
                    console.log("conf_data['url'] " + conf_data['url'])
                    // if (conferenceDetailPage.url === conf_data['url'] ) { // update UI only when showing same page
                    var obj = JSON.parse(parseSchedule(http.responseText, http.responseXML))
                    obj.parser = parserVersion
                    for (var key in conf_data) {
                        obj[key] = conf_data[key]
                    }
                    data = obj
                    status = "idle"
                    updateUIConference(data);
                    // }

                    configSet( conf_data['url']+"/cache", JSON.stringify(data) )
                    if (data.version !== undefined) {
                        configSet(conf_data['url']+"/version", data.version)
                    }
                    configSet(conf_data['url'] + "/stamp", scheduleStamp(http))

                    var speakers_url = pretalxSpeakersUrl(conf_data['url'])
                    if (speakers_url !== "") {
                        download_pretalx_speakers(speakers_url, conf_data['url'])
                    }

                } else { // offline or error while downloading
                    console.log("error downloading ")
                    status = "offline"
                }
            }

        }
        http.setRequestHeader("Content-Type", "application/x-www-form-urlencoded;");
        //http.setRequestHeader("Content-length", params.length);
        http.setRequestHeader("Connection", "close");
        //        http.send(params)
        http.send()

    }

    // pretalx exports the schedule as frab XML without avatars and with short bios. The public API has them:
    // https://talks.openalt.cz/openalt-2026/schedule/export/schedule.xml
    // -> https://talks.openalt.cz/api/events/openalt-2026/speakers/
    function pretalxSpeakersUrl(url) {
        var m = url.match(/^(https?:\/\/[^\/]+)\/([^\/]+)\/schedule\/export\/schedule\.xml$/)
        if (m === null) {
            return ""
        }
        return m[1] + "/api/events/" + m[2] + "/speakers/"
    }

    function download_pretalx_speakers(api_url, conf_url) {
        console.log("Downloading " + api_url + " ...")
        var http = new XMLHttpRequest()
        http.open("GET", api_url, true)
        http.onreadystatechange = function() {
            if (http.readyState != 4) {
                return
            }
            if (http.status != 200) {
                console.log("Cannot download " + api_url + ": " + http.status)
                return
            }

            var speakers
            try {
                speakers = JSON.parse(http.responseText)
            } catch (e) {
                console.log("Invalid speakers from " + api_url + ": " + e)
                return
            }

            var d = data
            if (d.url !== conf_url || !Array.isArray(d.users) || !Array.isArray(speakers.results)) {
                return
            }

            // the XML has numeric person ids, the API has codes, so match by name
            for (var i = 0; i < speakers.results.length; i++) {
                var speaker = speakers.results[i]
                for (var j = 0; j < d.users.length; j++) {
                    var user = d.users[j]
                    if (user.name !== speaker.name) {
                        continue
                    }
                    if (speaker.avatar_url) {
                        user.avatar = speaker.avatar_url
                    }
                    if (speaker.biography) {
                        user.bio = speaker.biography
                    }
                }
            }
            data = d
            configSet(conf_url + "/cache", JSON.stringify(data))

            if (speakers.next) {
                download_pretalx_speakers(speakers.next, conf_url)
            }
        }
        http.send()
    }

    function getFavorites(url) {
        return JSON.parse(configGet(url+"/favorites", "[]"));
    }

    function setFavorites(url, _fav) {
        configSet(url+"/favorites", JSON.stringify(_fav));
    }

    // the favorites of the open conference that start after now, at most count of them
    function upcomingFavorites(favorites, now, count) {
        var result = [];
        if (data === undefined || data.sessions === undefined) {
            return result;
        }
        for (var i = 0; i < data.sessions.length && result.length < count; i++) {
            var s = data.sessions[i];
            if (parseInt(s.event_start, 10) > now && favorites.indexOf(String(s.session_id)) !== -1) {
                result.push(s);
            }
        }
        return result;
    }

    function updateUIConference(conf_data) {
        // console.log(JSON.stringify(conf_data, null, 2))
        conferenceDetailPage.name = conf_data['title'];
        conferenceDetailPage.reload(conf_data);
        schedulePage.reloadFavorites(getFavorites(conf_data['url']));
        schedulePage.reload(conf_data)
        mapPage.reload(conf_data);

    }

    function updateUI() {

        conferenceListPage.reload(conferences)

        //        coverPage.reload(data)
        //        coverPage.coundownTarget = data.days[0]

        //        secondPage.load(data.events);
    }

    function getSpeakerDetail(name) {
        var usersArray = data.users
        if (!Array.isArray(usersArray)) {
            console.error("User array not loaded. Searching for " + name)
            return {}
        }
        for (var i = 0; i < usersArray.length; i++) {
            var user = usersArray[i];
            if (user.username === name) {
                return user;
            }
        }
        console.error("Cannot find user " + name)
        return {}
    }
}
