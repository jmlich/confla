import QtQuick 2.0
import "functions.js" as F


Rectangle {
    id: scheduleGridDelegate

    property bool highlighted: mouse.pressed
    signal clicked()

    property int startTime;
    property int endTime;
//    property alias roomShort: roomLabel.text;
    property color roomColor
    readonly property color textColor: F.textColorOn(color)
    property string speakers_str;
    property string title;
    property int currentTimestamp;
    property bool inFavorites: false;
    property real fontScale: 1
    readonly property int fontSize: Math.round(styler.themeFontSizeMedium * fontScale)
    readonly property bool running: currentTimestamp >= startTime && currentTimestamp < endTime
    // short talks (FOSDEM lightning talks have 5 minutes) get one line without vertical padding and a smaller font
    readonly property bool shortBox: height < 2 * fontSize + 2 * styler.themePaddingMedium

    clip: true;
    border.color: running ? textColor : styler.themeSecondaryColor;
    border.width: running ? 2 : 1
    color: highlighted ? Qt.darker(roomColor) : roomColor
//    border.color: inFavorites ? Qt.lighter(styler.themeHighlightColor) : Theme.background_color_pressed;

    // the part of a running talk that is over
    Rectangle {
        visible: running
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: running ? parent.height * (currentTimestamp - startTime) / (endTime - startTime) : 0
        color: scheduleGridDelegate.textColor
        opacity: 0.15
    }

    Text {
        anchors.left: parent.left;
        anchors.top: parent.top;
        anchors.right: parent.right;
        anchors.bottom: parent.bottom;
        anchors.leftMargin: styler.themePaddingMedium
        anchors.rightMargin: styler.themePaddingMedium
        anchors.topMargin: shortBox ? 0 : styler.themePaddingMedium
        anchors.bottomMargin: shortBox ? 0 : styler.themePaddingMedium
        font.pixelSize: shortBox ? Math.max(6, Math.min(fontSize, Math.floor(parent.height * 0.75))) : fontSize;

        text: (speakers_str !== "") ? (speakers_str + ": " + title) : title
        color: scheduleGridDelegate.textColor
        opacity: (currentTimestamp > endTime) ? 0.6 : 1
        wrapMode: shortBox ? Text.NoWrap : Text.Wrap;
        verticalAlignment: shortBox ? Text.AlignVCenter : Text.AlignTop
        textFormat: Text.RichText;

    }

    Image {
        visible: inFavorites;
        source: "./images/ic_favorite_white_48dp.png"
        anchors.right: parent.right;
        anchors.bottom: parent.bottom;
        fillMode: Image.PreserveAspectFit;
        height: Math.min(24, parent.height);
        anchors.margins: styler.themePaddingMedium;
        opacity: 0.5;
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        onClicked: scheduleGridDelegate.clicked()
    }


}
