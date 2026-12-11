import QtQuick 2.0
import QtTest 1.0
import "qrc:/qml/functions.js" as F

// Descriptions come as HTML (FOSDEM), Markdown (pretalx) or plain text (iCalendar).
TestCase {
    name: "RichText"

    function test_richText_data() {
        return [
            { tag: "empty", text: "", expected: "" },
            { tag: "undefined", text: undefined, expected: "" },
            { tag: "HTML stays", text: "<p>FOSDEM welcome and opening talk.</p>",
              expected: "<p>FOSDEM welcome and opening talk.</p>" },
            { tag: "paragraphs", text: "First line\nsecond line\n\nNext paragraph",
              expected: "<p>First line<br>second line</p><p>Next paragraph</p>" },
            { tag: "Windows line ends", text: "One\r\n\r\nTwo", expected: "<p>One</p><p>Two</p>" },
            { tag: "escaped", text: "a < b & c", expected: "<p>a &lt; b &amp; c</p>" },
            { tag: "bold and italic", text: "**bold** and *italic* and _also_, snake_case_name",
              expected: "<p><b>bold</b> and <i>italic</i> and <i>also</i>, snake_case_name</p>" },
            { tag: "link", text: "[OpenID Connect](https://openid.net/developers/how-connect-works/)",
              expected: "<p><a href=\"https://openid.net/developers/how-connect-works/\">OpenID Connect</a></p>" },
            { tag: "bare URL", text: "See https://amazfish.example/docs.",
              expected: "<p>See <a href=\"https://amazfish.example/docs.\">https://amazfish.example/docs.</a></p>" },
            { tag: "code", text: "Run `make **all**`", expected: "<p>Run <code>make **all**</code></p>" },
            { tag: "list", text: "Topics:\n\n- PineTime\n- Bangle.js\n  and more\n* AsteroidOS",
              expected: "<p>Topics:</p><ul><li>PineTime</li><li>Bangle.js and more</li><li>AsteroidOS</li></ul>" },
            { tag: "numbered list", text: "1. one\n2) two", expected: "<ol><li>one</li><li>two</li></ol>" },
            { tag: "heading", text: "## Outline\nText", expected: "<h5>Outline</h5><p>Text</p>" },
            { tag: "code block", text: "```\nif a < b:\n```", expected: "<pre>if a &lt; b:\n</pre>" }
        ]
    }

    function test_richText(data) {
        compare(F.richText(data.text), data.expected)
    }
}
