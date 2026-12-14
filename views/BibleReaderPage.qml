import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import "../theme"
import "../components"

Item {
    id: root
    focus: true

    readonly property bool isWide: width >= Theme.wideBreakpoint
    property string bookName: "Gen"
    property int chapterNum: 1
    property int targetVerse: 1
    property string bookNameCn: dbManager.getBookName(bookName)
    property bool cameFromMap: false
    property var allBooksCache: []

    signal returnToMapRequested()

    Settings {
        id: pageSettings
        category: "BibleReading"
        property string lastBook: "Gen"
        property int lastChapter: 1
        property int lastVerse: 1
        property int fontSize: 17
    }

    function hasOpenOverlay() {
        return selectorSheet.visible;
    }

    function closeTopOverlay() {
        if (selectorSheet.visible) selectorSheet.close();
    }

    function forceLoadVerses(book, chapter, verse, fromMap) {
        bookName = book;
        chapterNum = chapter;
        targetVerse = verse;
        cameFromMap = (fromMap === true);
        bookNameCn = dbManager.getBookName(bookName);
        loadVerses();
    }

    function saveState() {
        pageSettings.lastBook = bookName;
        pageSettings.lastChapter = chapterNum;
        pageSettings.lastVerse = targetVerse;
    }

    function loadVerses() {
        var verses = dbManager.getVerses(bookName, chapterNum);
        verseModel.clear();
        var targetIndex = 0;
        for (var i = 0; i < verses.length; i++) {
            verseModel.append(verses[i]);
            if (verses[i].verse === targetVerse) {
                targetIndex = i;
            }
        }
        scrollToTimer.targetIndex = targetIndex;
        scrollToTimer.restart();
        saveState();
    }

    function nextChapter() {
        var maxCh = dbManager.getChapterCount(bookName);
        if (chapterNum < maxCh) {
            chapterNum++;
            targetVerse = 1;
            loadVerses();
        } else {
            for (var i = 0; i < allBooksCache.length - 1; i++) {
                if (allBooksCache[i].short_name === bookName) {
                    forceLoadVerses(allBooksCache[i + 1].short_name, 1, 1, cameFromMap);
                    break;
                }
            }
        }
    }

    function prevChapter() {
        if (chapterNum > 1) {
            chapterNum--;
            targetVerse = 1;
            loadVerses();
        } else {
            for (var i = 1; i < allBooksCache.length; i++) {
                if (allBooksCache[i].short_name === bookName) {
                    var prevBook = allBooksCache[i - 1].short_name;
                    var maxCh = dbManager.getChapterCount(prevBook);
                    forceLoadVerses(prevBook, maxCh, 1, cameFromMap);
                    break;
                }
            }
        }
    }

    Keys.onLeftPressed: prevChapter()
    Keys.onRightPressed: nextChapter()

    Component.onCompleted: {
        allBooksCache = dbManager.getAllBooks();
        bookName = pageSettings.lastBook;
        chapterNum = pageSettings.lastChapter;
        targetVerse = pageSettings.lastVerse;
        bookNameCn = dbManager.getBookName(bookName);
        loadVerses();
    }

    ListModel { id: verseModel }

    Timer {
        id: scrollToTimer
        interval: 80
        property int targetIndex: 0
        onTriggered: verseList.positionViewAtIndex(targetIndex, ListView.Center)
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Desktop Book Directory Sidebar
        Rectangle {
            visible: root.isWide
            Layout.preferredWidth: 220
            Layout.fillHeight: true
            color: Theme.surfaceMuted

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.border
                anchors.right: parent.right
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    height: 56
                    color: Theme.surfaceMuted

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        text: "圣经目录"
                        font.pixelSize: 15
                        font.bold: true
                        color: Theme.textPrimary
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.border
                        anchors.bottom: parent.bottom
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.allBooksCache

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 40
                        color: root.bookName === modelData.short_name ? Theme.primaryLight : (bookRowArea.containsMouse ? Theme.surfaceHover : "transparent")

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 16
                            text: modelData.name_cn
                            font.pixelSize: 14
                            font.bold: root.bookName === modelData.short_name
                            color: root.bookName === modelData.short_name ? Theme.primary : Theme.textPrimary
                        }

                        MouseArea {
                            id: bookRowArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.forceLoadVerses(modelData.short_name, 1, 1, root.cameFromMap)
                        }
                    }
                }
            }
        }

        // Main Reading Pane
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Top Header Bar
            Rectangle {
                Layout.fillWidth: true
                height: 56
                color: Theme.surface

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.border
                    anchors.bottom: parent.bottom
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 8

                    // Back to Map Pill
                    Rectangle {
                        visible: root.cameFromMap
                        width: backMapTxt.implicitWidth + 18
                        height: 32
                        radius: 16
                        color: Theme.primaryLight
                        border.color: Theme.primaryBorder
                        border.width: 1

                        Text {
                            id: backMapTxt
                            anchors.centerIn: parent
                            text: "← 返回地图"
                            font.pixelSize: 13
                            color: Theme.primary
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.cameFromMap = false;
                                root.returnToMapRequested();
                            }
                        }
                    }

                    Item { Layout.fillWidth: true; visible: !root.cameFromMap }

                    // Chapter Selector Trigger
                    Rectangle {
                        Layout.alignment: Qt.AlignCenter
                        width: titleRow.implicitWidth + 24
                        height: 36
                        radius: 18
                        color: titleArea.containsMouse ? Theme.surfaceHover : Theme.surfaceMuted

                        RowLayout {
                            id: titleRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: root.bookNameCn + " 第 " + root.chapterNum + " 章"
                                font.pixelSize: 16
                                font.bold: true
                                color: Theme.textPrimary
                            }
                            Text {
                                text: "▼"
                                font.pixelSize: 11
                                color: Theme.textSecondary
                            }
                        }

                        MouseArea {
                            id: titleArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: selectorSheet.openFor(root.bookName, root.chapterNum)
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Font size controls
                    Row {
                        spacing: 4
                        Rectangle {
                            width: 30
                            height: 30
                            radius: 6
                            color: Theme.surfaceMuted
                            Text { anchors.centerIn: parent; text: "A-"; font.pixelSize: 12; color: Theme.textSecondary }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pageSettings.fontSize = Math.max(13, pageSettings.fontSize - 1)
                            }
                        }
                        Rectangle {
                            width: 30
                            height: 30
                            radius: 6
                            color: Theme.surfaceMuted
                            Text { anchors.centerIn: parent; text: "A+"; font.pixelSize: 12; color: Theme.textSecondary }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pageSettings.fontSize = Math.min(26, pageSettings.fontSize + 1)
                            }
                        }
                    }
                }
            }

            // Verses List
            ListView {
                id: verseList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                topMargin: 14
                bottomMargin: 20
                model: verseModel

                delegate: Item {
                    width: ListView.view.width
                    height: verseBox.implicitHeight + 12

                    Rectangle {
                        id: verseBox
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(parent.width - 28, 740)
                        implicitHeight: verseRow.implicitHeight + 20
                        radius: Theme.radiusSmall
                        color: model.verse === root.targetVerse ? Theme.verseHighlight : "transparent"

                        RowLayout {
                            id: verseRow
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 12

                            Text {
                                text: model.verse
                                color: Theme.primary
                                font.pixelSize: pageSettings.fontSize - 1
                                font.bold: true
                                Layout.preferredWidth: 28
                                Layout.alignment: Qt.AlignTop
                            }

                            Text {
                                text: model.content
                                wrapMode: Text.WordWrap
                                font.pixelSize: pageSettings.fontSize
                                lineHeight: 1.65
                                color: Theme.textPrimary
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                            }
                        }

                        TapHandler {
                            onTapped: {
                                root.targetVerse = model.verse;
                                root.saveState();
                            }
                        }
                    }
                }

                footer: Item {
                    width: ListView.view.width
                    height: 82

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 16

                        Rectangle {
                            width: 110
                            height: 40
                            radius: Theme.radiusSmall
                            color: prevChArea.containsMouse ? Theme.surfaceHover : Theme.surface
                            border.color: Theme.border
                            border.width: 1
                            Text { anchors.centerIn: parent; text: "← 上一章"; font.pixelSize: 14; color: Theme.textPrimary }
                            MouseArea {
                                id: prevChArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.prevChapter()
                            }
                        }

                        Rectangle {
                            width: 110
                            height: 40
                            radius: Theme.radiusSmall
                            color: nextChArea.containsMouse ? "#1D4ED8" : Theme.primary
                            Text { anchors.centerIn: parent; text: "下一章 →"; font.pixelSize: 14; color: "white" }
                            MouseArea {
                                id: nextChArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.nextChapter()
                            }
                        }
                    }
                }
            }
        }
    }

    VerseSelectorSheet {
        id: selectorSheet
        width: root.isWide ? Math.min(parent.width - 40, 520) : parent.width
        height: root.isWide ? Math.min(parent.height - 60, 580) : parent.height * 0.82
        x: root.isWide ? (parent.width - width) / 2 : 0
        y: root.isWide ? (parent.height - height) / 2 : (parent.height - height)
        onVersePicked: function(book, ch, v) {
            root.forceLoadVerses(book, ch, v, root.cameFromMap);
        }
    }
}
