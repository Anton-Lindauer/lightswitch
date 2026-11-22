import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    title: "General"

    property string cfg_startConfig
    property string cfg_startConfigDefault

    onCfg_startConfigChanged: {
        const i = startBox.indexOfValue(cfg_startConfig)
        if (i >= 0)
            startBox.currentIndex = i
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        QQC.Label {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "Set the night light state when the system is started"
        }

        QQC.ComboBox {
            id: startBox
            Layout.alignment: Qt.AlignHCenter

            implicitContentWidthPolicy: QQC.ComboBox.WidestText

            textRole: "text"
            valueRole: "value"
            model: [
                { value: "lastSession", text: "Use last session" },
                { value: "activate", text: "Activate night light" },
                { value: "deactivate", text: "Deactivate night light" },
                { value: "default", text: "Use system default" },
            ]

            Component.onCompleted: {
                const i = indexOfValue(page.cfg_startConfig)
                if (i >= 0)
                    currentIndex = i
            }

            onActivated: page.cfg_startConfig = currentValue
        }
    }
}