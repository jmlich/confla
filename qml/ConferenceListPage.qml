import QtQuick 2.0
import "components/platform"
import "functions.js" as F

PageListPL {
    id: page
    //% "Confla"
    title: qsTrId("application-title")
    titleIcon: "qrc:/icons/scalable/harbour-confla.svg"

    signal selectConference(variant conf_data, bool replace );

    property bool showPastConferences: false

    pageMenu: PageMenuPL {
        PageMenuItemPL {
            text: page.showPastConferences ?
                      //% "Hide past conferences"
                      qsTrId("conference-list-page-menu-hide-past") :
                      //% "Show past conferences"
                      qsTrId("conference-list-page-menu-show-past")
            iconSource: styler.iconHistory
            onClicked: {
                page.showPastConferences = !page.showPastConferences
                dataSource.configSet("show_past_conferences", page.showPastConferences ? "true" : "false")
                dataSource.updateUI()
            }
        }
    }

    ListModel {
        id: conferencesListModel;
    }

    model: conferencesListModel
    placeholderEnabled: (conferencesListModel.count == 0)
    //% "List of conferences is empty"
    placeholderText: qsTrId("conference-list-page-list-is-empty")

    delegate: ListItemPL {
        id: delegate
        contentHeight: Math.max(delegateText.paintedHeight, icon.height) + 2*styler.themePaddingMedium;

        // the same square for every conference, also without a logo
        Image {
            id: icon;
            anchors.top: parent.top;
            anchors.left: parent.left
            anchors.topMargin: styler.themePaddingMedium;
            anchors.leftMargin: styler.themePaddingMedium;
            width: styler.themeIconSizeLarge
            height: styler.themeIconSizeLarge
            sourceSize.width: styler.themeIconSizeLarge
            sourceSize.height: styler.themeIconSizeLarge
            fillMode: Image.PreserveAspectFit
            asynchronous: true

            source: (model.icon !== undefined) ? model.icon : "";
        }


        Text {
            id: delegateText
            anchors.left: icon.right
            anchors.margins: styler.themePaddingMedium
            anchors.right: parent.right
            text: model.title
            anchors.verticalCenter: parent.verticalCenter

            color: delegate.highlighted ? styler.themeHighlightColor : styler.themePrimaryColor;

            wrapMode: Text.Wrap;
            textFormat: Text.RichText;
            font.pixelSize: styler.themeFontSizeMedium

        }
        onClicked: {
            selectConference(conferenceAt(index), false);
        }

    }



    function conferenceAt(i) {
        var item = conferencesListModel.get(i)
        return {
            "url": item.url,
            "icon": item.icon,
            "title": item.title,
            "version": item.version,
            "rooms": JSON.parse(item.rooms),
            "c3nav_base": item.c3nav_base,
            "links": JSON.parse(item.links),
        }
    }

    // opens the conference when it is still in the list, ended conferences are listed only on request
    function openConference(url) {
        for (var i = 0; i < conferencesListModel.count; i++) {
            if (conferencesListModel.get(i).url === url) {
                selectConference(conferenceAt(i), false);
                return;
            }
        }
    }

    // website, venue maps and other pages of the conference
    function conferenceLinks(conf) {
        if (conf.metadata !== undefined && conf.metadata.links !== undefined) {
            return conf.metadata.links
        }
        return []
    }

    // the indoor navigation of FOSDEM and CCC, rooms with a c3nav_slug open in it
    function conferenceC3navBase(conf) {
        if (conf.metadata !== undefined && conf.metadata.c3nav_base !== undefined) {
            return conf.metadata.c3nav_base
        }
        return ""
    }

    // Giggity keeps room locations in metadata.rooms, some menu entries have them at the top level
    function conferenceRooms(conf) {
        if (conf.metadata !== undefined && conf.metadata.rooms !== undefined) {
            return conf.metadata.rooms
        }
        if (conf.rooms !== undefined) {
            return conf.rooms
        }
        return []
    }

    function reload(d) {
        conferencesListModel.clear();

        if (d.schedules !== undefined) {
            var confs = d.schedules;
            var conf;
            for (var i = 0; i < confs.length; i++) {
                conf = confs[i];

                var endDate = new Date(conf.end);
                endDate.setDate(endDate.getDate() + 1); // make sure not to hide event on its last day, because it is 00:00 not 23:59

                var now = new Date();

                if (endDate < now && !showPastConferences) {
                    // console.log("SKIP " + conf.title + " (in past " + endDate + ")")
                    continue;
                }

                var selectObj = {
                    "url": conf.url,
                    "icon": (conf.metadata !== undefined && conf.metadata.icon !== undefined) ? conf.metadata.icon: "",
                    "title": conf.title,
                    "version": conf.version,
                    // ListModel would turn an array into a nested model, keep it as JSON
                    "rooms": JSON.stringify(conferenceRooms(conf)),
                    "c3nav_base": conferenceC3navBase(conf),
                    "links": JSON.stringify(conferenceLinks(conf)),
                }

                conferencesListModel.append(selectObj)
                // console.error(JSON.stringify(conf, null, 2));
            }
            if (confs.length === 1) {
                conf = confs[0];
                var selectObj = {
                    "url": conf.url,
                    "icon": (conf.metadata !== undefined && conf.metadata.icon !== undefined) ? conf.metadata.icon: "",
                    "title": conf.title,
                    "version": conf.version,
                    "rooms": conferenceRooms(conf),
                    "c3nav_base": conferenceC3navBase(conf),
                    "links": conferenceLinks(conf),
                }

                console.log("select conference: " + JSON.stringify(selectObj, null, 2))
                selectConference(selectObj, true);
            }
        }

        // selectConference(
        //     {
        //         "url":"https://talks.openalt.cz/openalt-2025/schedule/export/schedule.xml",
        //         "icon":"https://gitlab.com/uploads/-/system/project/avatar/45099900/logo_konference-150.png",
        //         "title":"OpenALT 2025",
        //         "version":2025102700
        //     }
        //     , true)

        //        console.error("here " + JSON.stringify(d) )
    }
}
