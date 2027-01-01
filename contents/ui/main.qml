import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.workspace.dbus as DBus
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    toolTipSubText: stateText

// true = deactivated, false = activated
    readonly property bool isPaused: nightLightProps.properties.inhibited === true

    readonly property bool isAvailable: nightLightProps.properties.available !== false
                                        && nightLightProps.properties.enabled !== false

    readonly property bool stateKnown: nightLightProps.properties.inhibited !== undefined
    readonly property bool servicesReady: kwinWatcher.registered && accelWatcher.registered

    property bool startupDone: false
    property int startupAttempts: 0

// stateText isn't used in the compact view representation, only in the full representation as a placeholder; 
// will be replaced by toolTipSubText
    readonly property string stateText: !isAvailable ? "Night light is not available. Go to settings > night light and set it to always on." : (isPaused ? "Night light is disabled. Click to enable it." : "Night light is enabled. Click to disable it.")

    readonly property string stateIcon: !isAvailable ? "kt-pause" : (isPaused ? Qt.resolvedUrl("../images/sun.svg") : Qt.resolvedUrl("../images/moon.svg"))

    onIsPausedChanged: {
        if (startupDone && isAvailable)
            Plasmoid.configuration.lastPaused = isPaused
    }

    Component.onCompleted: nightLightProps.updateAll()

    function applyStartup() {
        if (!isAvailable)
            return
            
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
        toggleNightLight()
    }

    function toggleNightLight() {
        const message = new DBus.dbusMessage({
            service: "org.kde.kglobalaccel",
            path: "/component/kwin",
            iface: "org.kde.kglobalaccel.Component",
            member: "invokeShortcut",
            arguments: [new DBus.string("Toggle Night Color")],
            signature: "(s)"
        })
        console.log("signature:", message.signature, "arguments:", message.arguments)
    
        DBus.SessionBus.asyncCall(message,
            () => refreshTimer.restart(),
            (error) => console.log("Toggle failed:", error.error.message))
    }

    DBus.Properties {
        id: nightLightProps
        busType: DBus.BusType.Session
        service: "org.kde.KWin"
        path: "/org/kde/KWin/NightLight"
        iface: "org.kde.KWin.NightLight"
    }

    DBus.DBusServiceWatcher {
        id: kwinWatcher
        busType: DBus.BusType.Session
        watchedService: "org.kde.KWin"
        onRegisteredChanged: {
            if (registered)
                nightLightProps.updateAll()
        }
    }

    DBus.DBusServiceWatcher {
        id: accelWatcher
        busType: DBus.BusType.Session
        watchedService: "org.kde.kglobalaccel"
    }

// Reads the state again shortly after a toggle
    Timer {
        id: refreshTimer
        interval: 300
        onTriggered: nightLightProps.updateAll()
    }

// Paces the startup attempts and refreshes the state every 3s
    Timer {
        interval: 3000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
// Also prevents the loading of the stored state, if the user changes it before the widget
            if (root.stateKnown && root.servicesReady && !root.startupDone)
                root.applyStartup()

            nightLightProps.updateAll()
        }
    }

    compactRepresentation: MouseArea {
        Layout.minimumWidth: Plasmoid.configuration.compactIconSize
        Layout.minimumHeight: Plasmoid.configuration.compactIconSize

        onClicked: {
            root.startupDone = true
            if (root.isAvailable)
                root.toggleNightLight()
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Plasmoid.configuration.compactIconSize
            height: width
            source: root.stateIcon
            isMask: true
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