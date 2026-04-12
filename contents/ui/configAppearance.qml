import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "lib/ThemeManifest.js" as ThemeManifest

KCM.SimpleKCM {
    id: page

    title: i18n("Appearance")

    property string cfg_theme: "moebooru"
    property string cfg_themeDefault: "moebooru"
    property alias cfg_showSeconds: showSecondsCheckBox.checked
    property bool cfg_showSecondsDefault: false
    property string cfg_timeFormatMode: "system"
    property string cfg_timeFormatModeDefault: "system"

    readonly property url manifestUrl: Qt.resolvedUrl("../assets/themes/manifest.json")
    readonly property var themeManifest: ThemeManifest.loadManifest(manifestUrl)
    readonly property var themeOptionsModel: ThemeManifest.themeOptions(themeManifest, "moebooru")

    function syncThemeSelection() {
        const resolvedTheme = ThemeManifest.resolveThemeId(themeManifest, cfg_theme, "moebooru");
        const index = themeCombo.indexOfValue(resolvedTheme);
        if (index >= 0) {
            themeCombo.currentIndex = index;
        }
    }

    function syncTimeFormatSelection() {
        const index = timeFormatCombo.indexOfValue(cfg_timeFormatMode);
        if (index >= 0) {
            timeFormatCombo.currentIndex = index;
        }
    }

    onCfg_themeChanged: syncThemeSelection()
    onCfg_timeFormatModeChanged: syncTimeFormatSelection()

    Component.onCompleted: {
        syncThemeSelection();
        syncTimeFormatSelection();
    }

    Kirigami.FormLayout {
        anchors.fill: parent

        QQC2.ComboBox {
            id: themeCombo

            Kirigami.FormData.label: i18n("Theme:")
            model: page.themeOptionsModel
            textRole: "label"
            valueRole: "value"

            onActivated: page.cfg_theme = currentValue
        }

        QQC2.CheckBox {
            id: showSecondsCheckBox

            text: i18n("Show seconds")
        }

        QQC2.ComboBox {
            id: timeFormatCombo

            Kirigami.FormData.label: i18n("Time format:")
            model: [
                {
                    label: i18n("Follow system"),
                    value: "system"
                },
                {
                    label: i18n("24-hour"),
                    value: "24h"
                },
                {
                    label: i18n("12-hour"),
                    value: "12h"
                }
            ]
            textRole: "label"
            valueRole: "value"

            onActivated: page.cfg_timeFormatMode = currentValue
        }
    }
}
