// Lock screen with its own number pad. A session lock hides every other surface,
// the on-screen keyboard included, so the keys must be part of the lock itself.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

ShellRoot {
	id: root
	property string pin: ""
	property int fails: 0
	property bool wait: false
	property string note: "Enter PIN"
	readonly property int testSeconds: parseInt(Quickshell.env("LOCK_TEST_SECONDS") || "0")

	function open() { lock.locked = false; Qt.quit() }
	function key(k) {
		if (wait || pam.active) return
		if (k === "del") pin = pin.slice(0, -1)
		else if (k === "ok") { if (pin.length) { note = "Checking"; pam.start() } }
		else if (pin.length < 16) pin += k
	}

	PamContext {
		id: pam
		config: "omarchy-phone-lock"
		onPamMessage: if (responseRequired) { respond(root.pin); root.pin = "" }
		onCompleted: result => {
			root.pin = ""
			if (result === PamResult.Success) { root.open(); return }
			root.fails++
			root.note = "Wrong PIN"
			root.wait = true
			hold.interval = root.fails < 5 ? 1000 : 30000
			if (root.fails >= 5) root.note = "Wrong PIN, wait 30 seconds"
			hold.start()
		}
	}
	Timer { id: hold; onTriggered: { root.wait = false; root.note = "Enter PIN" } }
	Timer { interval: root.testSeconds * 1000; running: root.testSeconds > 0; onTriggered: root.open() }

	WlSessionLock {
		id: lock
		locked: true
		WlSessionLockSurface {
			color: "#11121a"
			Column {
				anchors.centerIn: parent
				spacing: parent.height * 0.03
				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					color: "#c0caf5"; font.pixelSize: 64
					text: Qt.formatTime(clock.date, "hh:mm")
					SystemClock { id: clock; precision: SystemClock.Minutes }
				}
				Text { anchors.horizontalCenter: parent.horizontalCenter; color: "#a9b1d6"; font.pixelSize: 20; text: root.note }
				Text { anchors.horizontalCenter: parent.horizontalCenter; color: "#7aa2f7"; font.pixelSize: 28; height: 34; text: "●".repeat(root.pin.length) }
				Grid {
					anchors.horizontalCenter: parent.horizontalCenter
					columns: 3; spacing: 14
					Repeater {
						model: ["1","2","3","4","5","6","7","8","9","del","0","ok"]
						Rectangle {
							required property string modelData
							width: 84; height: 72; radius: 0
							color: tap.pressed ? "#3b4261" : "#1f2335"
							opacity: root.wait ? 0.4 : 1
							Text { anchors.centerIn: parent; color: "#c0caf5"; font.pixelSize: 28
								text: modelData === "del" ? "⌫" : modelData === "ok" ? "OK" : modelData }
							MouseArea { id: tap; anchors.fill: parent; onPressed: root.key(modelData) }
						}
					}
				}
			}
		}
	}
}
