// obtains sensor values for resource usage. implements waiting time and availability check logic

import QtQuick

import org.kde.ksysguard.sensors as Sensors

Item {
    id: usageSensors

    required property string mode
    required property bool   isActive

    readonly property var sensorIdsByMode: ({
        cpu:  { usage: "cpu/all/usage",               used: "",                     total: "" },
        ram:  { usage: "memory/physical/usedPercent", used: "memory/physical/used", total: "memory/physical/total" },
        gpu:  { usage: "gpu/all/usage",               used: "",                     total: "" },
        vram: { usage: "gpu/all/usedPercent",         used: "gpu/all/usedVram",     total: "gpu/all/totalVram" },
    })
    readonly property var  sensorIds:        sensorIdsByMode[mode]
    readonly property bool hasMemoryFigures: sensorIds.used !== ""

    readonly property int sensorWaitMs: 3000
    property bool hasWaited: false

    readonly property bool   isReady:      usageSensor.status === Sensors.Sensor.Ready
    readonly property bool   isMissing:    !isReady && hasWaited
    readonly property real   usagePercent: usageSensor.value || 0
    readonly property string memoryText:   hasMemoryFigures ? usedSensor.formattedValue + " / " + totalSensor.formattedValue : ""

    signal availabilityChanged()

    onIsActiveChanged: if (!isActive) hasWaited = false

    Timer {
        id:       sensorWait
        interval: usageSensors.sensorWaitMs
        running:  usageSensors.isActive
        onTriggered: {
            usageSensors.hasWaited = true;
            usageSensors.availabilityChanged();
        }
    }

    Sensors.Sensor {
        id: usageSensor
        sensorId: usageSensors.sensorIds.usage
        enabled: usageSensors.isActive
        onSensorIdChanged: {
            usageSensors.hasWaited = false;
            sensorWait.restart();
        }
        onStatusChanged: usageSensors.availabilityChanged()
    }

    Sensors.Sensor {
        id: usedSensor
        sensorId: usageSensors.sensorIds.used
        enabled: usageSensors.isActive
    }

    Sensors.Sensor {
        id: totalSensor
        sensorId: usageSensors.sensorIds.total
        enabled: usageSensors.isActive
    }
}
