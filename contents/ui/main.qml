import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

// true = deactivated, false = activated
    property bool isPaused: false

    property bool stateKnown: false
    property bool startupDone: false
    property int startupAttempts: 0

    readonly property string readCmd: "qdbus6 org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.inhibited"

    readonly property string toggleCmd: "qdbus6 org.kde.kglobalaccel /component/kwin invokeShortcut 'Toggle Night Color'; " + "sleep 0.3; " + readCmd

    readonly property string stateText: isPaused ? "Night Light: OFF" : "Night Light: ON"

    property bool skipStartup: false

    onIsPausedChanged: {
        if (startupDone)
            Plasmoid.configuration.lastPaused = isPaused
    }

    function applyStartup() {
// Prevent the loading of the stored state, if the user changes it before the widget
        if (root.skipStartup) {
            startupDone = true
            return
        }

        const mode = Plasmoid.configuration.startConfig

// true = deactivate, false = activate night light
// "default" isn't listed as a seperate case, because it's the same as want = null
        let want = null
        if (mode === "activate")
            want = false
        else if (mode === "deactivate")
            want = true
        else if (mode === "lastSession")
            want = Plasmoid.configuration.lastPaused

        if (want === null || isPaused === want || startupAttempts >= 10) {
            startupDone = true
            return
        }

        startupAttempts++
        shell.connectSource(toggleCmd)
    }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []

        onNewData: (source, data) => {
            disconnectSource(source)
            const out = String(data["stdout"]).trim()
            if (out === "true" || out === "false") {
                root.isPaused = (out === "true")
                root.stateKnown = true
            } else {
                console.log("Unexpected output:", out, "stderr:", data["stderr"])
            }
        }
    }

// Refreshes the widget every 3s
    Timer {
        interval: 3000
        repeat: true
        running: true
        triggeredOnStart: true
// Load the starting config from the last session
        onTriggered: {
            if (root.stateKnown && !root.startupDone)
                root.applyStartup()

            shell.connectSource(root.readCmd)
        }
    }

    compactRepresentation: MouseArea {
        Layout.minimumWidth: label.implicitWidth
        Layout.minimumHeight: label.implicitHeight

        onClicked: {
            root.skipStartup = true
            shell.connectSource(root.toggleCmd)
        }

        PlasmaComponents.Label {
            id: label
            anchors.centerIn: parent
            text: root.stateText
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 12
        Layout.minimumHeight: Kirigami.Units.gridUnit * 6

        PlasmaComponents.Label {
            anchors.centerIn: parent
            text: root.stateText
        }
    }
}