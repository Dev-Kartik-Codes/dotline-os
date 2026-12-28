import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    implicitWidth: 260
    implicitHeight: 112
    Layout.minimumWidth: 180
    Layout.minimumHeight: 84

    property string hourText: "00"
    property string minuteText: "00"
    property string dateText: ""
    property bool colonVisible: true

    function updateClock() {
        const now = new Date()
        root.hourText = Qt.formatDateTime(now, "HH")
        root.minuteText = Qt.formatDateTime(now, "mm")
        root.dateText = Qt.formatDateTime(now, "ddd dd MMM yyyy").toUpperCase()
        root.colonVisible = (now.getSeconds() % 2 === 0)
    }

    Component.onCompleted: updateClock()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    Rectangle {
        anchors.fill: parent
        color: "#0C0C0C"
        border.color: "#2E2E2E"
        border.width: 1

        // 1px crimson top signal rule
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: "#D71921"
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4

                Text {
                    text: root.hourText
                    color: "#F5F5F3"
                    font.family: "Doto"
                    font.pixelSize: 48
                    font.weight: Font.Bold
                }

                Text {
                    text: ":"
                    color: "#D71921"
                    opacity: root.colonVisible ? 1.0 : 0.25
                    font.family: "Doto"
                    font.pixelSize: 48
                    font.weight: Font.Bold
                }

                Text {
                    text: root.minuteText
                    color: "#F5F5F3"
                    font.family: "Doto"
                    font.pixelSize: 48
                    font.weight: Font.Bold
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                color: "#2E2E2E"
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: "#D71921"
                }

                Text {
                    text: root.dateText
                    color: "#9A9A96"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 10
                    font.letterSpacing: 1.2
                }
            }
        }
    }
}
