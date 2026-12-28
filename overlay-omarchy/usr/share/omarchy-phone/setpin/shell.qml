// Choose the PIN on the phone itself. Nothing is shown or stored anywhere else.
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
	id: root
	property string pin: ""
	property string current: ""
	property string first: ""
	property bool had: false      // is there a PIN already?
	property bool done: false
	property int step: 1          // 0 = current PIN, 1 = new PIN, 2 = again
	property string note: ""
	readonly property string title: done ? "PIN is set" : step === 0 ? "Current PIN" : step === 1 ? "New PIN, 6 to 16 digits" : "Same PIN again"

	Process { command: ["test", "-e", "/etc/omarchy-phone/pin-set"]; running: true
		onExited: code => { root.had = code === 0; root.step = root.had ? 0 : 1 } }
	Process {
		id: save
		command: ["sudo", "-S", "-k", "-p", "", "/usr/local/bin/omarchy-phone-pin", "set"]
		stdinEnabled: true
		onStarted: { write((root.had ? root.current + "\n" : "") + root.first + "\n"); stdinEnabled = false }
		onExited: code => {
			root.first = ""; root.current = ""; stdinEnabled = true
			if (code === 0) { root.done = true; root.note = "Access over USB is now closed" }
			else { root.step = root.had ? 0 : 1; root.note = "That didn't work, nothing was changed" }
		}
	}
	function key(k) {
		if (save.running) return
		if (done) return
		note = ""
		if (k === "del") { pin = pin.slice(0, -1); return }
		if (k !== "ok") { if (pin.length < 16) pin += k; return }
		if (step === 0) { current = pin; pin = ""; step = 1; return }
		if (step === 1) { if (pin.length < 6) { note = "At least 6 digits"; return } first = pin; pin = ""; step = 2; return }
		if (pin !== first) { pin = ""; first = ""; step = 1; note = "They were different, start again"; return }
		pin = ""; note = "Saving"; save.running = true
	}

	FloatingWindow {
		title: "Set PIN"; color: "#11121a"; implicitWidth: 360; implicitHeight: 600
		Column {
			anchors.centerIn: parent; spacing: 16
			Text { anchors.horizontalCenter: parent.horizontalCenter; color: "#c0caf5"; font.pixelSize: 22; text: root.title }
			Text { anchors.horizontalCenter: parent.horizontalCenter; color: "#a9b1d6"; font.pixelSize: 15; height: 20; text: root.note }
			Text { anchors.horizontalCenter: parent.horizontalCenter; color: "#7aa2f7"; font.pixelSize: 24; height: 30; text: "●".repeat(root.pin.length) }
			Rectangle {
				visible: root.done; width: 276; height: 64; color: fin.pressed ? "#3b4261" : "#2f3b66"
				Text { anchors.centerIn: parent; color: "#c0caf5"; font.pixelSize: 22; text: "Done" }
				MouseArea { id: fin; anchors.fill: parent; onClicked: Qt.quit() }
			}
			Grid {
				visible: !root.done; columns: 3; spacing: 12
				Repeater {
					model: ["1","2","3","4","5","6","7","8","9","del","0","ok"]
					Rectangle {
						required property string modelData
						width: 84; height: 64; color: tap.pressed ? "#3b4261" : "#1f2335"
						Text { anchors.centerIn: parent; color: "#c0caf5"; font.pixelSize: 26; text: modelData === "del" ? "⌫" : modelData === "ok" ? "OK" : modelData }
						MouseArea { id: tap; anchors.fill: parent; onPressed: root.key(modelData) }
					}
				}
			}
			Rectangle {
				visible: !root.done; width: 276; height: 52; color: shut.pressed ? "#3b4261" : "#11121a"; border.width: 1; border.color: "#3b4261"
				Text { anchors.centerIn: parent; color: "#c0caf5"; font.pixelSize: 18; text: "Close" }
				MouseArea { id: shut; anchors.fill: parent; enabled: !save.running; onClicked: Qt.quit() }
			}
		}
	}
}
