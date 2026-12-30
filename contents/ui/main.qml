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

// stateText isn't used in the compact view anymore and will soon be moved to the tooltip
    readonly property string stateText: !isAvailable ? "Not available" : (isPaused ? "Night Light: OFF" : "Night Light: ON")

    readonly property string stateIcon: !isAvailable ? "kt-pause" : (isPaused ? "weather-clear-symbolic" : "weather-clear-night-symbolic.svg")

    property string availabilityCmd: "kreadconfig6 --file kwinrc --group NightColor --key Active --default false"

    property bool isAvailable: true

    onIsPausedChanged: {
    if (startupDone && isAvailable)
        Plasmoid.configuration.lastPaused = isPaused
    }

    function applyStartup() {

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

    function refreshStateText() {
        shell.connectSource(availabilityCmd)
    }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []

        onNewData: (source, data) => {
            disconnectSource(source)
            const out = String(data["stdout"]).trim()

            if(out !== "true" && out !== "false") {
                console.log("Unexpected output:", out, "stderr:", data["stderr"])
                return
            }

            if (source === root.availabilityCmd) {
                root.isAvailable = (out === "true")

            }else {
                root.isPaused = (out === "true")
                root.stateKnown = true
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
// Also prevents the loading of the stored state, if the user changes it before the widget
            if (root.stateKnown && !root.startupDone)
                root.applyStartup()

            root.refreshStateText()
            shell.connectSource(root.readCmd)
        }
    }

    compactRepresentation: MouseArea {
        Layout.minimumWidth: label.implicitWidth
        Layout.minimumHeight: label.implicitHeight

        onClicked: {
            root.startupDone = true
            if (root.isAvailable)
                shell.connectSource(root.toggleCmd)
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Plasmoid.configuration.compactIconSize
            height: width
            source: root.stateIcon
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