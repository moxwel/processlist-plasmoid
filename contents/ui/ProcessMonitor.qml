import QtQuick

import org.kde.coreaddons as KCoreAddons
import org.kde.ksysguard.process as Process
import org.kde.ksysguard.sensors as Sensors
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

    readonly property int sensorWaitMs: 3000
    property bool hasWaitedForSensors: false
    readonly property int gpuWarmupMs: 8000
    property bool isGpuDataReady: false

    readonly property var sensorIdsByMode: ({
        cpu:  { usage: "cpu/all/usage",               used: "",                     total: "" },
        ram:  { usage: "memory/physical/usedPercent", used: "memory/physical/used", total: "memory/physical/total" },
        gpu:  { usage: "gpu/all/usage",               used: "",                     total: "" },
        vram: { usage: "gpu/all/usedPercent",         used: "gpu/all/usedVram",     total: "gpu/all/totalVram" },
    })
    readonly property var sortAttributes: ({ cpu: "usage", ram: "memory", gpu: "gpu_usage", vram: "gpu_memory" })
    readonly property var sensorIds: sensorIdsByMode[mode]
    readonly property bool hasMemoryFigures: sensorIds.used !== ""
    readonly property string sortAttribute: sortAttributes[mode]
    readonly property bool isPercentList: mode === "cpu" || mode === "gpu"
    readonly property var baseAttributes: ["pid", "name", "command", "username", "startTime"]
    readonly property var filterAttributes: isGpuMode ? ["gpu_memory"] : []
    readonly property var processAttributes: [...new Set(baseAttributes.concat(filterAttributes, [sortAttribute]))]

    // latest sample, written by sample()
    property real usagePercent: 0
    property var processes: []
    property string memoryText: ""
    property string listMessage: i18n("Waiting for the first sample...")

    // stopping a process
    property string stopError: ""
    readonly property bool hasStopError: stopError !== ""
    property var pendingStop: null
    readonly property bool hasPendingStop: pendingStop !== null
    readonly property string stopQuestion: pendingStop ? i18n("Stop '%1' (PID: %2)?", pendingStop.name, pendingStop.pid) : ""

    onIsListNeededChanged: if (!isListNeeded) isGpuDataReady = false

    function openSystemMonitor(): void {
        launcher.connectSource("plasma-systemmonitor >/dev/null 2>&1 &");
    }

    function requestStop(process): void {
        stopError = "";
        const stop = { pid: process.pid, name: process.name, startTime: process.startTime };
        if (shouldConfirmStop) {
            pendingStop = stop;
            return;
        }
        stopProcess(stop);
    }

    function confirmStop(): void {
        const stop = pendingStop;
        pendingStop = null;
        stopProcess(stop);
    }

    function cancelStop(): void {
        pendingStop = null;
    }

    function clearStop(): void {
        stopError = "";
        pendingStop = null;
    }

    function readColumns(): var {
        const columns = {};
        for (let column = 0; column < processModel.columnCount(); column++) {
            const attribute = processModel.headerData(column, Qt.Horizontal, Process.ProcessDataModel.Attribute);
            columns[attribute] = column;
        }
        return columns;
    }

    function readValue(row, column, role): var {
        return processModel.data(processModel.index(row, column), role);
    }

    function describeProcess(row, columns): var {
        const name       = readValue(row, columns.name, Process.ProcessDataModel.Value);
        const command    = (readValue(row, columns.command, Process.ProcessDataModel.Value) || "").trim();
        const sortValue  = readValue(row, columns[sortAttribute], Process.ProcessDataModel.Value) || 0;
        const memoryText = readValue(row, columns[sortAttribute], Process.ProcessDataModel.FormattedValue);
        const usageText  = isPercentList ? sortValue.toFixed(1) + "%" : memoryText;
        const pid        = readValue(row, columns.pid, Process.ProcessDataModel.Value);
        const startTime  = readValue(row, columns.startTime, Process.ProcessDataModel.Value);
        return { pid: pid, name: name, command: command || name, usageText: usageText, sortValue: sortValue, startTime: startTime };
    }

    function readProcesses(): var {
        const columns = readColumns();
        const listed = [];
        for (let row = 0; row < processModel.rowCount(); row++) {
            const isOwn = readValue(row, columns.username, Process.ProcessDataModel.Value) === currentUser.loginName;
            const isShown = isOwn || isShowingSystemProcesses;
            if (!isShown) continue;
            const isGpuClient = isGpuMode && readValue(row, columns.gpu_memory, Process.ProcessDataModel.Value) > 0;
            const isSkippedByGpu = isGpuMode && !isGpuClient;
            if (isSkippedByGpu) continue;
            listed.push(describeProcess(row, columns));
        }
        listed.sort((first, second) => second.sortValue - first.sortValue);
        return listed.slice(0, processCount);
    }

    function findStartTime(pid): var {
        const columns = readColumns();
        for (let row = 0; row < processModel.rowCount(); row++) {
            const isSamePid = readValue(row, columns.pid, Process.ProcessDataModel.Value) === pid;
            if (isSamePid) return readValue(row, columns.startTime, Process.ProcessDataModel.Value);
        }
        return null;
    }

    function describeStopFailure(result): string {
        if (result === Process.Result.InsufficientPermissions) return i18n("You are not allowed to stop this process");
        if (result === Process.Result.NoSuchProcess) return i18n("The process ended or changed since the list was taken");
        return i18n("Could not stop the process");
    }

    function stopProcess(stop): void {
        const isSameProcess = findStartTime(stop.pid) === stop.startTime;
        if (!isSameProcess) {
            stopError = i18n("The process ended or changed since the list was taken");
            return;
        }
        const result = processController.sendSignal([stop.pid], Process.Signal.TerminateSignal);
        const hasFailed = result !== Process.Result.Success && result !== Process.Result.UserCancelled;
        if (hasFailed) stopError = describeStopFailure(result);
    }

    function sampleUsage(): void {
        const isReady = usageSensor.status === Sensors.Sensor.Ready;
        if (!isReady) return;
        usagePercent = usageSensor.value || 0;
        memoryText = hasMemoryFigures ? usedSensor.formattedValue + " / " + totalSensor.formattedValue : "";
    }

    function sampleProcesses(): void {
        const isModelFilled = processModel.rowCount() > 0;
        if (!isModelFilled) return;
        processes = readProcesses();
        const hasProcesses = processes.length > 0;
        const isWaitingForGpu = isGpuMode && !isGpuDataReady;
        const emptyText = isWaitingForGpu ? i18n("Waiting for the first sample...") : i18n("No processes to show");
        listMessage = hasProcesses ? "" : emptyText;
    }

    function sample(): void {
        const isUsageReady = usageSensor.status === Sensors.Sensor.Ready;
        const isMissingGpu = isGpuMode && !isUsageReady && hasWaitedForSensors;
        if (isMissingGpu) {
            processes = [];
            listMessage = i18n("System Monitor reports no GPU");
            return;
        }
        sampleUsage();
        if (isListNeeded) sampleProcesses();
    }

    KCoreAddons.KUser {
        id: currentUser
    }

    Sensors.Sensor {
        id: usageSensor
        sensorId: monitor.sensorIds.usage
        enabled: !monitor.isIdle
        onSensorIdChanged: {
            monitor.hasWaitedForSensors = false;
            sensorWait.restart();
        }
        onStatusChanged: monitor.sample()
    }

    Timer {
        id: sensorWait
        interval: monitor.sensorWaitMs
        running: true
        onTriggered: {
            monitor.hasWaitedForSensors = true;
            monitor.sample();
        }
    }

    Sensors.Sensor {
        id: usedSensor
        sensorId: monitor.sensorIds.used
        enabled: !monitor.isIdle
    }

    Sensors.Sensor {
        id: totalSensor
        sensorId: monitor.sensorIds.total
        enabled: !monitor.isIdle
    }

    Process.ProcessDataModel {
        id: processModel
        enabled: monitor.isListNeeded
        enabledAttributes: monitor.processAttributes
    }

    Timer {
        interval: monitor.gpuWarmupMs
        running: monitor.isListNeeded && monitor.isGpuMode
        onTriggered: {
            monitor.isGpuDataReady = true;
            monitor.sampleProcesses();
        }
    }

    Process.ProcessController {
        id: processController
        window: monitor.Window.window
    }

    Connections {
        target: processModel
        function onRowsInserted(): void {
            const isWaiting = monitor.processes.length === 0;
            if (isWaiting) monitor.sampleProcesses();
        }
    }

    Timer {
        interval: Math.max(2, monitor.intervalSec) * 1000
        running: !monitor.isIdle
        repeat: true
        triggeredOnStart: true
        onTriggered: monitor.sample()
    }

    Plasma5Support.DataSource {
        id: launcher
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
}

