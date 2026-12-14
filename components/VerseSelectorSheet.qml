import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

Popup {
    id: root
    modal: true
    focus: true
    padding: 0

    property int currentTab: 0
    property string selBook: "Gen"
    property int selChapter: 1
    property int selVerse: 1

    signal versePicked(string book, int chapter, int verse)

    function openFor(book, chapter) {
        selBook = book;
        selChapter = chapter;
        currentTab = 0;
        loadBooks();
        open();
    }

    function loadBooks() {
        bookModel.clear();
        var allBooks = dbManager.getAllBooks();
        for (var i = 0; i < allBooks.length; i++) {
            bookModel.append(allBooks[i]);
        }
    }

    function loadChapters() {
        chapterModel.clear();
        var count = dbManager.getChapterCount(selBook);
        for (var i = 1; i <= count; i++) {
            chapterModel.append({ num: i });
        }
    }

    function loadVerses() {
        verseNumModel.clear();
        var count = dbManager.getVerseCount(selBook, selChapter);
        for (var i = 1; i <= count; i++) {
            verseNumModel.append({ num: i });
        }
    }

    background: Rectangle {
        color: Theme.surface
        radius: Theme.radiusLarge
        border.color: Theme.border
        border.width: 1
    }

    ListModel { id: bookModel }
    ListModel { id: chapterModel }
    ListModel { id: verseNumModel }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true
            height: 52
            color: Theme.surfaceMuted
            radius: Theme.radiusLarge

            Rectangle {
                width: parent.width
                height: Theme.radiusLarge
                color: Theme.surfaceMuted
                anchors.bottom: parent.bottom
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16

                Text {
                    text: "选择经文"
                    font.pixelSize: 17
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Text {
                    text: "关闭"
                    font.pixelSize: 15
                    color: Theme.primary
                    TapHandler { onTapped: root.close() }
                }
            }
        }

        // Tabs
        RowLayout {
            Layout.fillWidth: true
            height: 42
            spacing: 0

            Repeater {
                model: ["卷", "章", "节"]
                delegate: Rectangle {
                    Layout.fillWidth: true
                    height: 42
                    color: root.currentTab === index ? Theme.surface : Theme.surfaceMuted

                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        font.pixelSize: 15
                        font.bold: root.currentTab === index
                        color: root.currentTab === index ? Theme.primary : Theme.textSecondary
                    }

                    Rectangle {
                        visible: root.currentTab === index
                        width: parent.width * 0.5
                        height: 2
                        color: Theme.primary
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    TapHandler {
                        onTapped: {
                            if (index === 0) {
                                root.currentTab = 0;
                            } else if (index === 1 && root.selBook !== "") {
                                root.loadChapters();
                                root.currentTab = 1;
                            } else if (index === 2 && root.selBook !== "" && root.selChapter > 0) {
                                root.loadVerses();
                                root.currentTab = 2;
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.border
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.currentTab

            // Book list
            ListView {
                clip: true
                model: bookModel
                section.property: "is_nt"
                section.criteria: ViewSection.FullString
                section.delegate: Rectangle {
                    width: ListView.view.width
                    height: 32
                    color: Theme.surfaceMuted
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        text: section === "true" ? "新约" : "旧约"
                        font.pixelSize: 13
                        font.bold: true
                        color: Theme.textSecondary
                    }
                }
                delegate: Rectangle {
                    width: ListView.view.width
                    height: 48
                    color: root.selBook === model.short_name ? Theme.primaryLight : Theme.surface

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        text: model.name_cn
                        font.pixelSize: 15
                        color: root.selBook === model.short_name ? Theme.primary : Theme.textPrimary
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.divider
                        anchors.bottom: parent.bottom
                    }

                    TapHandler {
                        onTapped: {
                            root.selBook = model.short_name;
                            root.selChapter = 1;
                            root.loadChapters();
                            root.currentTab = 1;
                        }
                    }
                }
            }

            // Chapter grid
            GridView {
                clip: true
                cellWidth: Math.max(56, width / 5)
                cellHeight: 50
                model: chapterModel
                delegate: Item {
                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 10
                        height: parent.height - 10
                        radius: Theme.radiusSmall
                        color: root.selChapter === model.num ? Theme.primary : Theme.surfaceMuted
                        Text {
                            anchors.centerIn: parent
                            text: model.num
                            font.pixelSize: 15
                            color: root.selChapter === model.num ? "white" : Theme.textPrimary
                        }
                    }
                    TapHandler {
                        onTapped: {
                            root.selChapter = model.num;
                            root.selVerse = 1;
                            root.loadVerses();
                            root.currentTab = 2;
                        }
                    }
                }
            }

            // Verse grid
            GridView {
                clip: true
                cellWidth: Math.max(56, width / 5)
                cellHeight: 50
                model: verseNumModel
                delegate: Item {
                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 10
                        height: parent.height - 10
                        radius: Theme.radiusSmall
                        color: Theme.surfaceMuted
                        Text {
                            anchors.centerIn: parent
                            text: model.num
                            font.pixelSize: 15
                            color: Theme.textPrimary
                        }
                    }
                    TapHandler {
                        onTapped: {
                            root.close();
                            root.versePicked(root.selBook, root.selChapter, model.num);
                        }
                    }
                }
            }
        }
    }
}
