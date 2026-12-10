// orchestrates UsageSensors, the ProcessTable and ProcessStopper. samples them on timer

import QtQuick

import org.kde.plasma.plasma5support as Plasma5Support

Item {
    id: monitor

    // what to sample, set by main.qml
    required property string mode
    required property bool   isListNeeded
    required property bool   isPercentDisplayed
    required property bool   isShowingSystemProcesses
    required property bool   shouldConfirmStop
    required property int    processCount
    required property int    intervalSec
    readonly property bool   isGpuMode: mode === "gpu" || mode === "vram"
    readonly property bool   isIdle: !isListNeeded && !isPercentDisplayed

    // latest sample, written by sample()
    property real usagePercent: 0
    property var processes: []
    property string memoryText: ""
    readonly property bool hasMemoryFigures: usageSensors.hasMemoryFigures
    property string listMessage: i18n("Waiting for the first sample...")

    readonly property bool   isUsageReady:    usageSensors.isReady
    readonly property bool   isUsageMissing:  usageSensors.isMissing
    readonly property string missingDataText: i18n("System Monitor is not sending data")

    // stopping a process
    readonly property alias stopError:      stopper.stopError
    readonly property alias hasStopError:   stopper.hasStopError
    readonly property alias pendingStop:    stopper.pendingStop
    readonly property alias hasPendingStop: stopper.hasPendingStop
    readonly property alias stopQuestion:   stopper.stopQuestion

    Plasma5Support.DataSource {
        id:        launcher
        engine:    "executable"
        onNewData: source => disconnectSource(source)
    }

    UsageSensors {
        id:       usageSensors
        mode:     monitor.mode
        isActive: !monitor.isIdle
        onAvailabilityChanged: monitor.sample()
    }

    ProcessTable {
        id:       processTable
        mode:     monitor.mode
        isActive: monitor.isListNeeded
        isShowingSystemProcesses: monitor.isShowingSystemProcesses
        processCount: monitor.processCount
        onFilled: {
            const isWaiting = monitor.processes.length === 0;
            if (isWaiting) monitor.sampleProcesses();
        }
        onHasWaitedChanged: monitor.sampleProcesses()
    }

    ProcessStopper {
        id: stopper
        processTable:      processTable
        shouldConfirmStop: monitor.shouldConfirmStop
    }

    function openSystemMonitor(): void {
        launcher.connectSource("plasma-systemmonitor >/dev/null 2>&1 &");
    }

    function requestStop(process): void {
        stopper.requestStop(process);
    }

    function confirmStop(): void {
        stopper.confirmStop();
    }

    function cancelStop(): void {
        stopper.cancelStop();
    }

    function clearStop(): void {
        stopper.clearStop();
    }

    function sampleUsage(): void {
        if (!usageSensors.isReady) return;
        usagePercent = usageSensors.usagePercent;
        memoryText = usageSensors.memoryText;
    }

    function describeEmptyList(): string {
        if (!processTable.hasWaited) return i18n("Waiting for the first sample...");
        if (!processTable.isFilled()) return missingDataText;
        return i18n("No processes to show");
    }

    function sampleProcesses(): void {
        const isMissingGpuColumn = isGpuMode && processTable.isFilled() && !processTable.hasSortColumn();
        if (isMissingGpuColumn) {
            processes   = [];
            listMessage = missingDataText;
            return;
        }
        processes          = processTable.isFilled() ? processTable.readProcesses() : [];
        const hasProcesses = processes.length > 0;
        listMessage        = hasProcesses ? "" : describeEmptyList();
    }

    function sample(): void {
        sampleUsage();
        if (isListNeeded) sampleProcesses();
    }

    Timer {
        interval: Math.max(2, monitor.intervalSec) * 1000
        running: !monitor.isIdle
        repeat: true
        triggeredOnStart: true
        onTriggered: monitor.sample()
    }
}
