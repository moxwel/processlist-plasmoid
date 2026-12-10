// reads the processes from libksysguard as a data source table. filter, sort and first model update logic

import QtQuick

import org.kde.coreaddons as KCoreAddons
import org.kde.ksysguard.process as Process

Item {
    id: processTable

    required property string mode
    required property bool   isActive
    required property bool   isShowingSystemProcesses
    required property int    processCount
    readonly property bool   isGpuMode: mode === "gpu" || mode === "vram"

    readonly property var    sortAttributes:    ({ cpu: "usage", ram: "memory", gpu: "gpu_usage", vram: "gpu_memory" })
    readonly property string sortAttribute:     sortAttributes[mode]
    readonly property bool   isPercentList:     mode === "cpu" || mode === "gpu"
    readonly property var    baseAttributes:    ["pid", "name", "command", "username", "startTime"]
    readonly property var    filterAttributes:  isGpuMode ? ["gpu_memory"] : []
    readonly property var    processAttributes: [...new Set(baseAttributes.concat(filterAttributes, [sortAttribute]))]

    readonly property int updatesToWait:           2
    readonly property int defaultUpdateIntervalMs: 2000
    property bool hasWaited: false

    signal filled()

    onIsActiveChanged: if (!isActive) hasWaited = false

    KCoreAddons.KUser {
        id: currentUser
    }

    Process.ProcessDataModel {
        id:      processModel
        enabled: processTable.isActive
        enabledAttributes: processTable.processAttributes
        onRowsInserted:    processTable.filled()
    }

    Process.ApplicationDataModel {
        id:      applicationModel
        enabled: processTable.isActive
        enabledAttributes: ["iconName"]
    }

    function isFilled(): bool {
        return processModel.rowCount() > 0;
    }

    function readColumns(): var {
        const columns = {};
        for (let column = 0; column < processModel.columnCount(); column++) {
            const attribute = processModel.headerData(column, Qt.Horizontal, Process.ProcessDataModel.Attribute);
            columns[attribute] = column;
        }
        return columns;
    }

    function hasSortColumn(): bool {
        return sortAttribute in readColumns();
    }

    function readValue(row, column, role): var {
        return processModel.data(processModel.index(row, column), role);
    }

    function readWaitMs(): int {
        const sortColumn       = readColumns()[sortAttribute];
        const updateIntervalMs = processModel.headerData(sortColumn, Qt.Horizontal, Process.ProcessDataModel.UpdateInterval);
        const intervalMs       = updateIntervalMs || defaultUpdateIntervalMs;
        return intervalMs * updatesToWait;
    }

    function readIconsByPid(): var {
        const iconsByPid = {};
        for (let row = 0; row < applicationModel.rowCount(); row++) {
            const appIndex = applicationModel.index(row, 0);
            const iconName = applicationModel.data(appIndex, Process.ProcessDataModel.Value);
            if (!iconName) continue;
            const pids = applicationModel.data(appIndex, Process.ProcessDataModel.PIDs) || [];
            for (const pid of pids) iconsByPid[pid] = iconName;
        }
        return iconsByPid;
    }

    function describeProcess(row, columns, iconsByPid, isOwn): var {
        const name       = readValue(row, columns.name, Process.ProcessDataModel.Value);
        const command    = (readValue(row, columns.command, Process.ProcessDataModel.Value) || "").trim();
        const sortValue  = readValue(row, columns[sortAttribute], Process.ProcessDataModel.Value) || 0;
        const memoryText = readValue(row, columns[sortAttribute], Process.ProcessDataModel.FormattedValue);
        const usageText  = isPercentList ? sortValue.toFixed(1) + "%" : memoryText;
        const pid        = readValue(row, columns.pid, Process.ProcessDataModel.Value);
        const startTime  = readValue(row, columns.startTime, Process.ProcessDataModel.Value);
        const iconName   = iconsByPid[pid] || "";
        const isSystem   = !isOwn;
        return { pid: pid, name: name, command: command || name, iconName: iconName, usageText: usageText, sortValue: sortValue, startTime: startTime, isSystem: isSystem };
    }

    function readProcesses(): var {
        const columns = readColumns();
        const iconsByPid = readIconsByPid();
        const listed = [];
        for (let row = 0; row < processModel.rowCount(); row++) {
            const isOwn = readValue(row, columns.username, Process.ProcessDataModel.Value) === currentUser.loginName;
            const isShown = isOwn || isShowingSystemProcesses;
            if (!isShown) continue;
            const isGpuClient = isGpuMode && readValue(row, columns.gpu_memory, Process.ProcessDataModel.Value) > 0;
            const isSkippedByGpu = isGpuMode && !isGpuClient;
            if (isSkippedByGpu) continue;
            listed.push(describeProcess(row, columns, iconsByPid, isOwn));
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

    Timer {
        running:          processTable.isActive
        onRunningChanged: if (running) interval = processTable.readWaitMs()
        onTriggered:      processTable.hasWaited = true
    }
}
