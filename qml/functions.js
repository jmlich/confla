.pragma library

// black or white text, whichever reads better on the background color
function textColorOn(background) {
    var luma = 0.299 * background.r + 0.587 * background.g + 0.114 * background.b
    return (luma > 0.5) ? "#000000" : "#ffffff"
}

function isSameDay(time) { // predpokladany @parametr time je timestamp odpovidajici dnu zacatku v 00:00:00
    var t2 = new Date().getTime()/1000;

    return ( (time-t2)  < 0); // je to ten den
}

function formatCountdown(time) {
    var t1 = time
    var t2 = new Date().getTime()/1000;

    var seconds = Math.abs(Math.floor(t1-t2));

    if (isNaN(seconds)) {
        return ""
    }

    var days = Math.floor(seconds / 86400);
    seconds = seconds - (days * 86400)

    var hours = Math.floor(seconds / 3600);
    seconds = seconds - (hours * 3600)

    var minutes = Math.floor(seconds / 60);

    seconds = Math.floor(seconds - (minutes * 60))


    //% "%n days"
    return qsTrId("format-days-countdown",days) + "\n" + pad2(hours) + ":" + pad2(minutes) + ":" + pad2(seconds)
}

function pad2(i) {
    if (i > 9) {
        return i
    }
    return "0"+i
}

function dayOfWeek(i) {
    var w = [
                //% "Sunday"
                qsTrId("dayofweek-sunday"),
                //% "Monday"
                qsTrId("dayofweek-monday"),
                //% "Tuesday"
                qsTrId("dayofweek-tuesday"),
                //% "Wednesday"
                qsTrId("dayofweek-wednesday"),
                //% "Thursday"
                qsTrId("dayofweek-thursday"),
                //% "Friday"
                qsTrId("dayofweek-friday"),
                //% "Saturday"
                qsTrId("dayofweek-saturday")
            ]
    return w[i];
}

function format_time_full(unix_timestamp) {
    var date = new Date(unix_timestamp*1000);
    var now = new Date();
    var hours = date.getHours();
    var minutes = date.getMinutes();

    var dateDay = Math.floor(date.getTime()/86400000);
    var nowDay = Math.floor(now.getTime()/86400000);
    var days = (nowDay - dateDay);

    var Hi = pad2(hours) + ":" +pad2(minutes);

    if (days < 1) {
        //% "Today"
        return qsTrId("daysofweek-today") + " " + Hi;
    } else if (days < 2) {
        //% "Yesterday"
        return qsTrId("daysofweek-yesterday") + " " + Hi;
    } else if (days >= 7) {
        return date.getFullYear() + "-" + pad2(date.getMonth()+1) + "-" + pad2(date.getDate()) + " " + Hi;
    } else {
        return dayOfWeek(date.getDay()) + " " + Hi;
    }

}

function format_time(unix_timestamp) {
    var date = new Date(unix_timestamp*1000);
    var hours = date.getHours();
    var minutes = date.getMinutes();
    return pad2(hours)+":"+pad2(minutes)
}

function username_to_fullname(username, allUsersArray) {
    for (var i = 0; i < allUsersArray.length; i++) {
        var current = allUsersArray[i];
        if (current.username === username) {
            return current.name;
        }
    }
    return '';
}

function make_speakers_str(speakers, allUsersArray ) {
    var str = "";
    if (!Array.isArray(speakers)) {
        return ""
    }
    for (var j = 0; j < speakers.length; j++) {
        str += username_to_fullname(speakers[j], allUsersArray);
        if ((speakers.length-1) != j) {
            str += ", ";
        }
    }
    return str;

}

function make_tags_str(tags_array) {
    var str = "";
    if (!Array.isArray(tags_array)) {
        return ""
    }

    for (var j = 0; j < tags_array.length; j++) {
        str += tags_array[j];
        if ((tags_array.length-1) != j) {
            str += ", ";
        }
    }
    return str;

}


/// GEO FUNCTIONS


var earth_radius = 6371000;

function rad2deg (rad) {
    return (180*rad)/Math.PI;
}

function deg2rad (deg) {
    return (deg/180)*Math.PI;
}


function formatDistance(d) {
    if (! d) {
        return "0"
    }

    if (d >= 1000) {
        return Math.round(d / 1000.0) + " km"
    } else if (d >= 100) {
        return Math.round(d) + " m"
    } else {
        return d.toFixed(1) + " m"
    }
}

function formatBearing(b) {
    return Math.round(b) + "°"
}

function formatCoordinate(lat, lon, c) {
    return getLat(lat, c) + " " + getLon(lon, c)
}

function getDM(l) {
    var out = Array(3);
    out[0] = (l > 0) ? 1 : -1
    l = out[0] * l
    out[1] = ("00" + Math.floor(l)).substr(-3, 3)
    out[2] = ("00" + ((l - Math.floor(l)) * 60).toFixed(3)).substr(-6, 6)
    return out
}

function getValueFromDM(sign, deg, min) {
    return sign*(deg + (min/60))
}

function getLat(lat, settings) {
    var l = Math.abs(lat)
    var c = "S";
    if (lat > 0) {
        c = "N"
    }
    if (settings.coordinateFormat === "D") {
        return c + " " + l.toFixed(5) + "°"
    } else if (settings.coordinateFormat === "DMS") {
        var mxt = (l - Math.floor(l)) * 60
        var s = (mxt - Math.floor(mxt)) * 60
        return c + " "+ Math.floor(l) + "° " + Math.floor(mxt) + "' " + Math.floor(s) + "''"
    } else {
        return c + " " + Math.floor(l) + "° " + ((l - Math.floor(l)) * 60).toFixed(3) + "'"
    }
}

function getLon(lon, settings) {
    var l = Math.abs(lon)
    var c = "W";
    if (lon > 0) {
        c = "E"
    }
    if (settings.coordinateFormat === "D") {
        return c + " " + l.toFixed(5) + "°"
    } else if (settings.coordinateFormat === "DMS") {
        var mxt = (l - Math.floor(l)) * 60
        var s = (mxt - Math.floor(mxt)) * 60
        return c + " "+ Math.floor(l) + "° " + Math.floor(mxt) + "' " + Math.floor(s) + "''"
    } else {
        return c + " " + Math.floor(l) + "° " + ((l - Math.floor(l)) * 60).toFixed(3) + "'"
    }
}

function getMapTile(url, x, y, zoom) {
    return url.replace("%(x)d", x).replace("%(y)d", y).replace("%(zoom)d", zoom);
}

function getBearingTo(lat, lon, tlat, tlon) {
    var lat1 = lat * (Math.PI/180.0);
    var lat2 = tlat * (Math.PI/180.0);

    var dlon = (tlon - lon) * (Math.PI/180.0);
    var y = Math.sin(dlon) * Math.cos(lat2);
    var x = Math.cos(lat1) * Math.sin(lat2) - Math.sin(lat1) * Math.cos(lat2) * Math.cos(dlon);
    return (360 + (Math.atan2(y, x)) * (180.0/Math.PI)) % 360;
}

function getDistanceTo(lat, lon, tlat, tlon) {
    var dlat = Math.pow(Math.sin((tlat-lat) * (Math.PI/180.0) / 2), 2)
    var dlon = Math.pow(Math.sin((tlon-lon) * (Math.PI/180.0) / 2), 2)
    var a = dlat + Math.cos(lat * (Math.PI/180.0)) * Math.cos(tlat * (Math.PI/180.0)) * dlon;
    var c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
    return 6371000.0 * c;
}

function euclidDistance(a_x, a_y, b_x, b_y) {
    var d_x = a_x-b_x;
    var d_y = a_y-b_y;
    return Math.sqrt(d_x*d_x + d_y*d_y)
}

function lineIntersection(Ax, Ay, Bx, By, Cx, Cy, Dx, Dy) {

    //  Fail if either line is undefined.
    if (Ax===Bx && Ay===By || Cx===Dx && Cy===Dy) return false;

    //  Fail if the segments share an end-point.
    if (Ax===Cx && Ay===Cy || Bx===Cx && By===Cy
            ||  Ax===Dx && Ay===Dy || Bx===Dx && By===Dy) {
        return false; }

    //  (1) Translate the system so that point A is on the origin.
    Bx-=Ax; By-=Ay;
    Cx-=Ax; Cy-=Ay;
    Dx-=Ax; Dy-=Ay;

    //  Discover the length of segment A-B.
    var distAB = Math.sqrt(Bx*Bx+By*By);

    //  (2) Rotate the system so that point B is on the positive X axis.
    var theCos=Bx/distAB;
    var theSin=By/distAB;
    var newX=Cx*theCos+Cy*theSin;
    Cy  =Cy*theCos-Cx*theSin; Cx=newX;
    newX=Dx*theCos+Dy*theSin;
    Dy  =Dy*theCos-Dx*theSin; Dx=newX;

    //  Fail if segment C-D doesn't cross line A-B.
    if (Cy<0. && Dy<0. || Cy>=0. && Dy>=0.) return false;

    //  (3) Discover the position of the intersection point along line A-B.
    var ABpos=Dx+(Cx-Dx)*Dy/(Dy-Cy);

    //  Fail if segment C-D crosses line A-B outside of segment A-B.
    if (ABpos<0. || ABpos>distAB) return false;

    //  (4) Apply the discovered position to line A-B in the original coordinate system.
    var X=Ax+ABpos*theCos;
    var Y=Ay+ABpos*theSin;

    //  Success.
    return true;

}

function getCoordByDistanceBearing(lat, lon, bear, dist) {

    var lat1 = deg2rad(lat);
    var lon1 = deg2rad(lon);
    var brng = deg2rad(bear);
    var d = dist/earth_radius;  // uhlova vzdalenost

    var dlat = d * Math.cos ( brng );
    if (Math.abs(dlat) < 1E-10) {
        dlat = 0;
    }

    var lat2 = lat1 + dlat;
    var dphi = Math.log(Math.tan(lat2/2+Math.PI/4)/Math.tan(lat1/2+Math.PI/4));


    var q = (isFinite(dlat/dphi)) ? dlat/dphi : Math.cos(lat1);  // E-W line gives dPhi=0

    var dLon = d*Math.sin(brng)/q;

    if (Math.abs(lat2) > Math.PI/2) {
        lat2 = (lat2 > 0) ? Math.PI-lat2 : -Math.PI-lat2;
    }


    var lon2 = (lon1+dLon+Math.PI)%(2*Math.PI) - Math.PI;

    return {lat: rad2deg(lat2),lon: rad2deg(lon2)};

}



String.prototype.trunc =
        function(n,useWordBoundary){
            var toLong = this.length>n,
                    s_ = toLong ? this.substr(0,n-1) : this;
            s_ = useWordBoundary && toLong ? s_.substr(0,s_.lastIndexOf(' ')) : s_;
            return  toLong ? s_ +'...' : s_;
        };

function escapeHtml(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// links, code, bold and italic in one line of Markdown, after escapeHtml
function markdownInline(text) {
    var code = [];
    // code first, so that nothing inside it is formatted
    text = text.replace(/`([^`]+)`/g, function(all, c) {
        code.push("<code>" + c + "</code>");
        return "\u0000" + (code.length - 1) + "\u0000";
    });
    text = text.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, "<a href=\"$2\">$1</a>");
    text = text.replace(/&lt;(https?:\/\/[^\s&]+)&gt;/g, "<a href=\"$1\">$1</a>");
    text = text.replace(/(^|[\s(])(https?:\/\/[^\s<)]+)/g, "$1<a href=\"$2\">$2</a>");
    text = text.replace(/(\*\*|__)(?=\S)([\s\S]*?\S)\1/g, "<b>$2</b>");
    text = text.replace(/(^|[^*\w])\*(?=\S)([^*]*?\S)\*/g, "$1<i>$2</i>");
    text = text.replace(/(^|[^_\w])_(?=\S)([^_]*?\S)_(?!\w)/g, "$1<i>$2</i>");
    return text.replace(/\u0000(\d+)\u0000/g, function(all, i) {
        return code[parseInt(i, 10)];
    });
}

// Descriptions are HTML (FOSDEM), Markdown (pretalx) or plain text (iCalendar). Gives HTML for Text.RichText.
// Text.MarkdownText needs Qt 5.14, Sailfish OS has Qt 5.6.
function richText(text) {
    if (text === undefined || text === null || text === "") {
        return "";
    }
    if (/<\/?(p|br|a|ul|ol|li|em|strong|b|i|div|span|h[1-6])(\s[^>]*)?\/?>/i.test(text)) {
        return text;
    }

    var lines = escapeHtml(text.replace(/\r\n?/g, "\n")).split("\n");
    var html = "";
    var paragraph = [];
    var listTag = "";
    var inCode = false;

    function closeParagraph() {
        if (paragraph.length > 0) {
            html += "<p>" + markdownInline(paragraph.join("<br>")) + "</p>";
            paragraph = [];
        }
    }

    function closeList() {
        if (listTag !== "") {
            html += "</" + listTag + ">";
            listTag = "";
        }
    }

    for (var i = 0; i < lines.length; i++) {
        var line = lines[i];
        if (/^\s*```/.test(line)) {
            closeParagraph();
            closeList();
            html += inCode ? "</pre>" : "<pre>";
            inCode = !inCode;
            continue;
        }
        if (inCode) {
            html += line + "\n";
            continue;
        }
        var heading = line.match(/^\s*(#{1,6})\s+(.*?)\s*#*\s*$/);
        var bullet = line.match(/^\s*[-*+]\s+(.*)$/);
        var numbered = line.match(/^\s*\d+[.)]\s+(.*)$/);
        if (/^\s*$/.test(line)) {
            closeParagraph();
            closeList();
        } else if (heading !== null) {
            closeParagraph();
            closeList();
            // h4 and smaller, the page title is the largest text
            var level = Math.min(heading[1].length + 3, 6);
            html += "<h" + level + ">" + markdownInline(heading[2]) + "</h" + level + ">";
        } else if (bullet !== null || numbered !== null) {
            closeParagraph();
            var tag = (bullet !== null) ? "ul" : "ol";
            if (listTag !== tag) {
                closeList();
                html += "<" + tag + ">";
                listTag = tag;
            }
            html += "<li>" + markdownInline((bullet !== null) ? bullet[1] : numbered[1]) + "</li>";
        } else if (listTag !== "" && /^\s+/.test(line)) {
            // continuation of a list item
            html = html.replace(/<\/li>$/, " " + markdownInline(line.trim()) + "</li>");
        } else {
            closeList();
            paragraph.push(line);
        }
    }
    if (inCode) {
        html += "</pre>";
    }
    closeParagraph();
    closeList();
    return html;
}

// Letters with accents and the letter search uses for them
var accentLetters = {
    "a": "áàâäãåāăą", "c": "çćĉċč", "d": "ďđ", "e": "éèêëēĕėęě", "g": "ĝğġģ", "h": "ĥħ",
    "i": "íìîïĩīĭįı", "j": "ĵ", "k": "ķ", "l": "ĺļľŀł", "n": "ñńņňŉ", "o": "óòôöõøōŏő",
    "r": "ŕŗř", "s": "śŝşšș", "t": "ţťŧț", "u": "úùûüũūŭůűų", "y": "ýÿŷ", "z": "źżž"
};
var searchLetters = {};
for (var base in accentLetters) {
    for (var k = 0; k < accentLetters[base].length; k++) {
        searchLetters[accentLetters[base].charAt(k)] = base;
    }
}

// Lowercase text without accents, so that "otvoreny" finds "Otvorený"
function searchText(text) {
    var lower = String(text).toLowerCase();
    var result = "";
    for (var i = 0; i < lower.length; i++) {
        var c = lower.charAt(i);
        result += (searchLetters[c] !== undefined) ? searchLetters[c] : c;
    }
    return result;
}

// True when the text from searchText() contains every word of the query
function matchesSearch(text, query) {
    var words = searchText(query).split(/\s+/);
    for (var i = 0; i < words.length; i++) {
        if (words[i] !== "" && text.indexOf(words[i]) === -1) {
            return false;
        }
    }
    return true;
}

// Where a schedule room is, as Giggity finds it: the first menu room whose name, a regular expression,
// matches. A room with a c3nav_slug opens in the indoor navigation, others on a map. Empty when unknown.
function roomLocation(rooms, c3navBase, roomName) {
    if (rooms === undefined || roomName === "") {
        return "";
    }
    for (var i = 0; i < rooms.length; i++) {
        var room = rooms[i];
        if (!new RegExp("^(" + room.name + ")$").test(roomName)) {
            continue;
        }
        if (room.c3nav_slug !== undefined && c3navBase) {
            return c3navBase + "/l/" + room.c3nav_slug;
        }
        if (room.latlon !== undefined) {
            var name = (room.show_name !== undefined) ? room.show_name + " (" + roomName + ")" : roomName;
            return "geo:0,0?q=" + room.latlon[0] + "," + room.latlon[1] + "(" + encodeURIComponent(name) + ")";
        }
    }
    return "";
}
