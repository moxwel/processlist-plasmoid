// builds ProcessMonitor and the compact and full representations. implements logic for popup, display mode and tooltip

import QtQuick

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root

    // values of "display" setting
    readonly property int displayIconOnly: 0
    readonly property int displayPercentOnly: 1
    readonly property int displayIconAndPercent: 2
    readonly property int displayNameAndPercent: 3

    // state of the list
    property bool isPaused: false

    // widget mode
    readonly property string mode:             "@MODE@"
    readonly property bool   isGpuMode:        mode === "gpu" || mode === "vram"
    readonly property bool   hasMemoryFigures: processMonitor.hasMemoryFigures

    readonly property var    resourceNames: ({ cpu: i18n("CPU"), ram: i18n("RAM"), gpu: i18n("GPU"), vram: i18n("VRAM") })
    readonly property string appIcon:       Plasmoid.configuration.icon || "@ICON@"
    readonly property string resourceName:  resourceNames[mode]

    // on desktop the list is always on screen; in a panel only while the popup is open
    readonly property bool isOnDesktop: Plasmoid.formFactor === PlasmaCore.Types.Planar
    readonly property bool isListNeeded: !isPaused && (expanded || isOnDesktop)

    // settings
    readonly property int displayMode: Plasmoid.configuration.display
    readonly property bool isIconDisplayed: displayMode === displayIconOnly || displayMode === displayIconAndPercent
    readonly property bool isPercentDisplayed: displayMode !== displayIconOnly
    readonly property bool isNameDisplayed: displayMode === displayNameAndPercent
    readonly property bool isShowingSystemProcesses: !isGpuMode && Plasmoid.configuration.showSystemProcesses // gpu and vram lists are always user

    // figures as text
    readonly property string missingUsageText: "--"
    readonly property string usageTextDecimal: processMonitor.isUsageReady ? processMonitor.usagePercent.toFixed(1) + "%" : missingUsageText
    readonly property string usageTextRounded: processMonitor.isUsageReady ? Math.round(processMonitor.usagePercent) + "%" : missingUsageText
    readonly property string intervalText: Plasmoid.configuration.interval + "s"

    // popup header
    readonly property string processSourceText: isShowingSystemProcesses ? "SYS" : "USR"
    readonly property string memorySuffix: hasMemoryFigures ? "  (" + processMonitor.memoryText + ")" : ""
    readonly property string headerTitle: resourceName + " [" + processSourceText + "]"
    readonly property string headerFigures: usageTextDecimal + " (" + intervalText + ")" + memorySuffix
    readonly property string headerText: headerTitle + " — " + headerFigures

    // tooltip
    readonly property string tooltipUsageSuffix: isPercentDisplayed ? ": " + usageTextDecimal : ""
    readonly property string tooltipText: resourceName + tooltipUsageSuffix

    // text next to the panel icon
    readonly property string compactNamePrefix: isNameDisplayed ? resourceName + ": " : ""
    readonly property string compactText: compactNamePrefix + usageTextRounded

    function togglePopup(): void {
        expanded = !expanded;
    }

    ProcessMonitor {
        id: processMonitor
        mode: root.mode
        isListNeeded: root.isListNeeded
        isPercentDisplayed: root.isPercentDisplayed
        isShowingSystemProcesses: root.isShowingSystemProcesses
        shouldConfirmStop: Plasmoid.configuration.confirmStop
        processCount: Plasmoid.configuration.count
        intervalSec: Plasmoid.configuration.interval
    }

    Plasmoid.icon: appIcon
    toolTipMainText: tooltipText
    onExpandedChanged: if (!root.expanded) processMonitor.clearStop()

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }

    fullRepresentation: FullRepresentation {
        plasmoidItem: root
        monitor: processMonitor
    }
}
