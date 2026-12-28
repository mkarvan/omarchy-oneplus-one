// After how long without a touch the screen goes dark. On battery the phone then sleeps.
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
	id: root
	property string now: ""
	Process { command: ["omarchy-phone-screenoff", "get"]; running: true
		stdout: StdioCollector { onStreamFinished: root.now = text.trim() } }
	function choose(v) { now = v; Quickshell.execDetached(["omarchy-phone-screenoff", v]) }

	FloatingWindow {
		title: "Screen off"; color: "#11121a"; implicitWidth: 360; implicitHeight: 600
		Column {
			anchors.centerIn: parent; spacing: 8
			Text { anchors.horizontalCenter: parent.horizontalCenter; color: "#c0caf5"; font.pixelSize: 22; text: "Screen off after" }
			Text { width: 300; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: "#a9b1d6"; font.pixelSize: 14; bottomPadding: 6
				text: "without a touch. On battery the phone goes to sleep about 15 seconds later." }
			Repeater {
				model: [["15", "15 seconds"], ["30", "30 seconds"], ["60", "1 minute"], ["120", "2 minutes"], ["300", "5 minutes"], ["600", "10 minutes"], ["never", "Never"]]
				Rectangle {
					required property var modelData
					readonly property bool on: root.now === modelData[0]
					width: 300; height: 52; radius: 0; color: tap.pressed ? "#3b4261" : on ? "#2f3b66" : "#1f2335"
					Text { anchors.verticalCenter: parent.verticalCenter; x: 16; color: "#c0caf5"; font.pixelSize: 18; text: modelData[1] }
					Text { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 16; color: "#7aa2f7"; font.pixelSize: 20; text: on ? "✓" : "" }
					MouseArea { id: tap; anchors.fill: parent; onClicked: root.choose(modelData[0]) }
				}
			}
			Rectangle {
				width: 300; height: 52; color: shut.pressed ? "#3b4261" : "#11121a"; border.width: 1; border.color: "#3b4261"
				Text { anchors.centerIn: parent; color: "#c0caf5"; font.pixelSize: 18; text: "Close" }
				MouseArea { id: shut; anchors.fill: parent; onClicked: Qt.quit() }
			}
		}
	}
}
