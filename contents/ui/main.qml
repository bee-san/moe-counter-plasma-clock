import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.clock
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "lib/ThemeManifest.js" as ThemeManifest

PlasmoidItem {
    id: root

    width: Kirigami.Units.gridUnit * 14
    height: Kirigami.Units.gridUnit * 5
    implicitWidth: Kirigami.Units.gridUnit * 14
    implicitHeight: Kirigami.Units.gridUnit * 5

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property url manifestUrl: Qt.resolvedUrl("../assets/themes/manifest.json")
    readonly property var themeManifest: ThemeManifest.loadManifest(manifestUrl)
    readonly property string fallbackThemeId: ThemeManifest.defaultThemeId(themeManifest, "moebooru")
    readonly property string activeThemeId: ThemeManifest.resolveThemeId(themeManifest, Plasmoid.configuration.theme, fallbackThemeId)
    readonly property var activeTheme: ThemeManifest.themeData(themeManifest, activeThemeId)
    readonly property real digitAspectRatio: ThemeManifest.maxDigitAspectRatio(activeTheme)
    readonly property real fallbackSeparatorAspectRatio: 0.16
    readonly property real separatorAspectRatio: ThemeManifest.separatorAspectRatio(activeTheme, fallbackSeparatorAspectRatio)
    readonly property real suffixGapRatio: timeState.period.length > 0 ? 0.12 : 0
    readonly property real suffixFontScale: 0.32
    readonly property real suffixTextAspectRatio: timeState.period.length > 0
        ? (suffixMetrics.advanceWidth(timeState.period) / suffixMetrics.font.pixelSize) * suffixFontScale * 1.15
        : 0
    readonly property var timeState: buildTimeState()
    readonly property var displayCells: buildDisplayCells()
    readonly property real totalAspectUnits: calculateTotalAspectUnits()
    readonly property real renderHeight: Math.max(1, Math.min(height, width / Math.max(totalAspectUnits, 1)))
    readonly property real renderWidth: renderHeight * totalAspectUnits

    Clock {
        id: clock

        trackSeconds: Plasmoid.configuration.showSeconds
    }

    FontMetrics {
        id: suffixMetrics

        font.bold: true
        font.pixelSize: 100
    }

    function zeroPad(value) {
        return value < 10 ? "0" + value : String(value);
    }

    function systemUses12HourClock() {
        const shortFormat = Qt.locale().timeFormat(Locale.ShortFormat);
        return shortFormat.indexOf("AP") !== -1
            || shortFormat.indexOf("ap") !== -1
            || shortFormat.indexOf("A") !== -1
            || shortFormat.indexOf("a") !== -1;
    }

    function resolvedTimeFormatMode() {
        if (Plasmoid.configuration.timeFormatMode === "12h") {
            return "12h";
        }

        if (Plasmoid.configuration.timeFormatMode === "24h") {
            return "24h";
        }

        return systemUses12HourClock() ? "12h" : "24h";
    }

    function buildTimeState() {
        const now = clock.dateTime;
        if (!now || !now.getHours) {
            return {
                text: "00:00",
                period: ""
            };
        }

        const use12HourClock = resolvedTimeFormatMode() === "12h";
        const hours24 = now.getHours();
        let hours = hours24;
        let period = "";

        if (use12HourClock) {
            period = hours24 < 12 ? "AM" : "PM";
            hours = hours24 % 12;
            if (hours === 0) {
                hours = 12;
            }
        }

        let text = zeroPad(hours) + ":" + zeroPad(now.getMinutes());

        if (Plasmoid.configuration.showSeconds) {
            text += ":" + zeroPad(now.getSeconds());
        }

        return {
            text: text,
            period: period
        };
    }

    function buildDisplayCells() {
        const cells = [];
        const characters = timeState.text.split("");

        for (let index = 0; index < characters.length; ++index) {
            const currentCharacter = characters[index];
            cells.push({
                kind: currentCharacter >= "0" && currentCharacter <= "9" ? "digit" : "separator",
                value: currentCharacter
            });
        }

        return cells;
    }

    function calculateTotalAspectUnits() {
        let total = 0;

        for (let index = 0; index < displayCells.length; ++index) {
            const currentCell = displayCells[index];
            total += currentCell.kind === "digit" ? digitAspectRatio : separatorAspectRatio;
        }

        if (timeState.period.length > 0) {
            total += suffixGapRatio + suffixTextAspectRatio;
        }

        return total;
    }

    function glyphSource(relativePath) {
        return Qt.resolvedUrl("../assets/themes/" + relativePath);
    }

    Item {
        anchors.fill: parent

        Item {
            id: clockCanvas

            anchors.centerIn: parent
            width: root.renderWidth
            height: root.renderHeight

            RowLayout {
                id: glyphRow

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Repeater {
                    model: root.displayCells

                    delegate: Item {
                        required property var modelData

                        readonly property bool isDigit: modelData.kind === "digit"
                        readonly property var glyphData: isDigit
                            ? ThemeManifest.glyph(root.activeTheme, modelData.value)
                            : ThemeManifest.separatorGlyph(root.activeTheme)
                        readonly property real aspectRatio: isDigit
                            ? root.digitAspectRatio
                            : root.separatorAspectRatio

                        Layout.preferredWidth: aspectRatio * clockCanvas.height
                        Layout.preferredHeight: clockCanvas.height

                        Image {
                            anchors.fill: parent
                            source: glyphData ? root.glyphSource(glyphData.path) : ""
                            visible: !!glyphData
                            asynchronous: true
                            cache: true
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }

                    }
                }
            }

            Item {
                id: periodContainer

                visible: root.timeState.period.length > 0
                anchors.left: glyphRow.right
                anchors.leftMargin: root.timeState.period.length > 0 ? root.suffixGapRatio * clockCanvas.height : 0
                anchors.bottom: glyphRow.bottom
                width: root.suffixTextAspectRatio * clockCanvas.height
                height: clockCanvas.height

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: root.suffixFontScale * clockCanvas.height
                    text: root.timeState.period
                    color: Kirigami.Theme.textColor
                    font.bold: true
                    font.pixelSize: height
                    horizontalAlignment: Text.AlignLeft
                    verticalAlignment: Text.AlignBottom
                    renderType: Text.NativeRendering
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: !root.activeTheme || !isFinite(root.renderWidth) || !isFinite(root.renderHeight)
            text: root.timeState.text + (root.timeState.period.length > 0 ? " " + root.timeState.period : "")
            color: Kirigami.Theme.textColor
            font.pixelSize: Math.max(12, parent.height * 0.4)
            renderType: Text.NativeRendering
        }
    }
}
