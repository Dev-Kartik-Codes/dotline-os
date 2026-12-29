import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: config.background || "#080808"

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string errorText: ""
    property string clockTime: ""
    property string clockDate: ""

    function updateClock() {
        var now = new Date()
        clockTime = Qt.formatDateTime(now, "HH:mm")
        clockDate = Qt.formatDateTime(now, "ddd dd MMM yyyy").toUpperCase()
    }

    function submitLogin() {
        errorText = ""
        sddm.login(userInput.text, passwordInput.text, root.sessionIndex)
    }

    Component.onCompleted: {
        updateClock()
        if (userInput.text.length > 0) {
            passwordInput.forceActiveFocus()
        } else {
            userInput.forceActiveFocus()
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.errorText = "AUTHENTICATION FAILED"
            passwordInput.text = ""
            passwordInput.forceActiveFocus()
        }
        function onLoginSucceeded() {
            root.errorText = ""
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 380
        height: cardCol.implicitHeight + 64
        color: config.surface || "#121212"
        border.color: config.border || "#2E2E2E"
        border.width: 1

        // 1px crimson top signal rule
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: config.accent || "#D71921"
        }

        ColumnLayout {
            id: cardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 32
            spacing: 14

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.clockTime
                color: config.foreground || "#F5F5F3"
                font.family: "Doto"
                font.pixelSize: 56
                font.weight: Font.Bold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.clockDate
                color: config.muted || "#9A9A96"
                font.family: "JetBrains Mono"
                font.pixelSize: 10
                font.letterSpacing: 1.5
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: config.border || "#2E2E2E"
            }

            // Username input box (pure QtQuick — zero SddmComponents version drift)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                color: "#0C0C0C"
                border.color: userInput.activeFocus ? (config.accent || "#D71921") : (config.border || "#2E2E2E")
                border.width: 1

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    text: "USER"
                    color: "#595956"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 10
                    visible: userInput.text.length === 0
                }

                TextInput {
                    id: userInput
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    text: userModel.lastUser
                    color: config.foreground || "#F5F5F3"
                    selectionColor: config.accent || "#D71921"
                    selectedTextColor: "#FFFFFF"
                    font.family: "Inter"
                    font.pixelSize: 12
                    clip: true
                    KeyNavigation.tab: passwordInput
                    onAccepted: passwordInput.forceActiveFocus()
                }
            }

            // Password input box
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                color: "#0C0C0C"
                border.color: passwordInput.activeFocus ? (config.accent || "#D71921") : (config.border || "#2E2E2E")
                border.width: 1

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    text: "PASSWORD"
                    color: "#595956"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 10
                    visible: passwordInput.text.length === 0
                }

                TextInput {
                    id: passwordInput
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: config.foreground || "#F5F5F3"
                    selectionColor: config.accent || "#D71921"
                    selectedTextColor: "#FFFFFF"
                    font.family: "Inter"
                    font.pixelSize: 12
                    clip: true
                    KeyNavigation.backtab: userInput
                    onAccepted: root.submitLogin()
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: root.errorText.length > 0
                text: root.errorText
                color: "#FF4D54"
                font.family: "JetBrains Mono"
                font.pixelSize: 10
                font.letterSpacing: 1.2
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                color: config.accent || "#D71921"

                Text {
                    anchors.centerIn: parent
                    text: "SIGN IN"
                    color: "#FFFFFF"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.letterSpacing: 1.6
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.submitLogin()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: "SESSION: " + (sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.DisplayRole) || "Wayland")
                    color: config.muted || "#9A9A96"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 9
                    elide: Text.ElideRight

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (sessionModel.rowCount() > 0) {
                                root.sessionIndex = (root.sessionIndex + 1) % sessionModel.rowCount()
                            }
                        }
                    }
                }

                Text {
                    text: "REBOOT"
                    color: config.muted || "#9A9A96"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 9
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sddm.reboot()
                    }
                }

                Text {
                    text: "POWER"
                    color: "#FF4D54"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 9
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sddm.powerOff()
                    }
                }
            }
        }
    }
}
