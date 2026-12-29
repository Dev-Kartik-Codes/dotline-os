import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    // Automatically show compact 1-line Doto clock inside the 28px top bar,
    // and expand to the 260x112 dot-matrix card on the desktop or when clicked.
    switchWidth: 160
    switchHeight: 80
    toolTipMainText: root.hourText + ":" + root.minuteText
    toolTipSubText: root.dateText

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

    compactRepresentation: Item {
        implicitWidth: compactRow.implicitWidth + 16
        implicitHeight: 24
        Layout.minimumWidth: compactRow.implicitWidth + 12
        Layout.fillHeight: true

        RowLayout {
            id: compactRow
            anchors.centerIn: parent
            spacing: 4

            Rectangle {
                width: 5
                height: 5
                radius: 2.5
                color: "#D71921"
            }

            Text {
                text: root.hourText
                color: "#F5F5F3"
                font.family: "Doto"
                font.pixelSize: 16
                font.weight: Font.Bold
            }

            Text {
                text: ":"
                color: "#D71921"
                opacity: root.colonVisible ? 1.0 : 0.25
                font.family: "Doto"
                font.pixelSize: 16
                font.weight: Font.Bold
            }

            Text {
                text: root.minuteText
                color: "#F5F5F3"
                font.family: "Doto"
                font.pixelSize: 16
                font.weight: Font.Bold
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.expanded = !root.expanded
        }
    }

    fullRepresentation: Rectangle {
        implicitWidth: 260
        implicitHeight: 112
        Layout.minimumWidth: 180
        Layout.minimumHeight: 84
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
