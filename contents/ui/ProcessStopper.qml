// implements confirmation and stop verification logic. stops only if the process has not changed since the list was taken

import QtQuick

import org.kde.ksysguard.process as Process

Item {
    id: stopper

    required property ProcessTable processTable
    required property bool         shouldConfirmStop

    property string stopError: ""
    readonly property bool hasStopError: stopError !== ""
    property var pendingStop: null
    readonly property bool hasPendingStop: pendingStop !== null
    readonly property string stopQuestion: pendingStop ? i18n("Stop '%1' (PID: %2)?", pendingStop.name, pendingStop.pid) : ""

    Process.ProcessController {
        id:     processController
        window: stopper.Window.window
    }

    function cancelStop(): void {
        pendingStop = null;
    }

    function clearStop(): void {
        stopError = "";
        pendingStop = null;
    }

    function describeStopFailure(result): string {
        if (result === Process.Result.InsufficientPermissions) return i18n("You are not allowed to stop this process");
        if (result === Process.Result.NoSuchProcess) return i18n("The process ended or changed since the list was taken");
        return i18n("Could not stop the process");
    }

    function stopProcess(stop): void {
        const isSameProcess = processTable.findStartTime(stop.pid) === stop.startTime;
        if (!isSameProcess) {
            stopError = i18n("The process ended or changed since the list was taken");
            return;
        }
        const result = processController.sendSignal([stop.pid], Process.Signal.TerminateSignal);
        const hasFailed = result !== Process.Result.Success && result !== Process.Result.UserCancelled;
        if (hasFailed) stopError = describeStopFailure(result);
    }

    function requestStop(process): void {
        stopError  = "";
        const stop = { pid: process.pid, name: process.name, startTime: process.startTime };
        if (shouldConfirmStop) {
            pendingStop = stop;
            return;
        }
        stopProcess(stop);
    }

    function confirmStop(): void {
        const stop  = pendingStop;
        pendingStop = null;
        stopProcess(stop);
    }
}
