import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    title: "Appearance"

    property alias cfg_compactIconSize: compactIconSizeBox.value
    property int cfg_compactIconSizeDefault

    Kirigami.FormLayout {
        QQC.SpinBox {
            id: compactIconSizeBox
            Kirigami.FormData.label: "Icon size in the task bar:"

            from: 1
            to: 100
            stepSize: 1
            editable: true
        }
    }
}