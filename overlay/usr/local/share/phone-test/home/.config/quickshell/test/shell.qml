import QtQuick
import Quickshell
import Quickshell.Io

PanelWindow {
    id: bar
    property int taps: 0
    anchors { top: true; left: true; right: true }
    implicitHeight: 48
    color: "#1a1b26"
    Process { id: gl; command: ["sh", "-c", "glmark2-es2-wayland -s 900x900 -b build:duration=6 -b texture:duration=6 -b shading:duration=6 > ~/logs/glmark2.log 2>&1"] }
    Text {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        color: "#c0caf5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
        text: Quickshell.env("PHONE_WM") + "  taps: " + bar.taps
    }
    Rectangle {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        width: 120; height: 36; radius: 8; color: area.pressed ? "#bb9af7" : "#7aa2f7"
        Text { anchors.centerIn: parent; text: gl.running ? "running" : "graphics test"; color: "#1a1b26"; font.pixelSize: 14 }
        MouseArea { id: area; anchors.fill: parent; onClicked: { bar.taps++; gl.running = true } }
    }
}
