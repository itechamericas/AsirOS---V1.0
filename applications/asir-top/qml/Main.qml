import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 1180
    height: 760
    minimumWidth: 860
    minimumHeight: 560
    title: "ASIR-TOP — Graphical Task Manager & htop (AsirOS 1.0)"
    color: AsirTheme.canvas

    property int currentTab: 0
    property int selectedPid: -1
    property string selectedUnit: ""

    // htop-style F-key shortcuts
    Shortcut { sequence: "F3"; onActivated: { win.currentTab = 0; searchBox.forceActiveFocus(); } }
    Shortcut { sequence: "F5"; onActivated: { top.refreshFast(); top.refreshServices(); } }
    Shortcut { sequence: "F9"; onActivated: { if (win.selectedPid > 1) top.sendSignal(win.selectedPid, 15); } }
    Shortcut { sequence: "F10"; onActivated: win.close() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceLg
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        // Top header: title + live summary pills + htop meters
        RowLayout {
            Layout.fillWidth: true
            spacing: AsirTheme.spaceMd
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "ASIR-TOP"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: "Tasks: " + (top.summary.tasks || 0)
                          + " (" + (top.summary.running || 0) + " running, " + (top.summary.threads || 0) + " threads)"
                          + "  ·  Load: " + (top.summary.load || "—")
                          + "  ·  Uptime: " + (top.summary.uptime || "—")
                          + (top.summary.kernel ? ("  ·  Kernel " + top.summary.kernel) : "")
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 12
                    color: AsirTheme.textMuted
                }
            }
            AsirButton { text: "Refresh (F5)"; primary: true; onClicked: { top.refreshFast(); top.refreshServices(); } }
        }

        // htop-style live CPU / Memory / Swap bar strip
        AsirSurface {
            Layout.fillWidth: true
            implicitHeight: 68
            elevated: true
            RowLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceMd
                spacing: AsirTheme.spaceLg

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "CPU"; font.family: AsirTheme.fontMono; font.pixelSize: 12; font.weight: Font.Bold; color: AsirTheme.accent }
                        Item { Layout.fillWidth: true }
                        Text { text: top.totalCpu.toFixed(1) + "%"; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 8; radius: 4; color: AsirTheme.glassFillSubtle
                        Rectangle { width: parent.width * Math.min(1, top.totalCpu / 100.0); height: parent.height; radius: 4; color: top.totalCpu > 85 ? AsirTheme.danger : AsirTheme.accent }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "MEM"; font.family: AsirTheme.fontMono; font.pixelSize: 12; font.weight: Font.Bold; color: AsirTheme.success }
                        Item { Layout.fillWidth: true }
                        Text { text: (top.memory.usedGb || "0") + " / " + (top.memory.totalGb || "0") + " GiB (" + ((top.memory.pct || 0).toFixed(0)) + "%)"; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 8; radius: 4; color: AsirTheme.glassFillSubtle
                        Rectangle { width: parent.width * Math.min(1, (top.memory.pct || 0) / 100.0); height: parent.height; radius: 4; color: (top.memory.pct || 0) > 85 ? AsirTheme.warning : AsirTheme.success }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "SWP"; font.family: AsirTheme.fontMono; font.pixelSize: 12; font.weight: Font.Bold; color: AsirTheme.warning }
                        Item { Layout.fillWidth: true }
                        Text { text: (top.memory.swapUsedGb || "0") + " / " + (top.memory.swapTotalGb || "0") + " GiB"; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 8; radius: 4; color: AsirTheme.glassFillSubtle
                        Rectangle { width: parent.width * Math.min(1, (top.memory.swapPct || 0) / 100.0); height: parent.height; radius: 4; color: AsirTheme.warning }
                    }
                }
            }
        }

        // Windows Task Manager navigation tabs
        RowLayout {
            Layout.fillWidth: true
            spacing: AsirTheme.spaceSm
            Repeater {
                model: ["Processes", "Performance", "Startup", "Users", "Services"]
                delegate: AsirButton {
                    required property string modelData
                    required property int index
                    text: modelData
                    primary: win.currentTab === index
                    onClicked: win.currentTab = index
                }
            }
            Item { Layout.fillWidth: true }
            Text {
                text: top.statusMessage
                font.family: AsirTheme.fontMono
                font.pixelSize: 11
                color: AsirTheme.textMuted
            }
        }

        // Tab views
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: win.currentTab

            // 0: Processes (htop + Task Manager)
            ColumnLayout {
                spacing: AsirTheme.spaceSm
                RowLayout {
                    Layout.fillWidth: true
                    spacing: AsirTheme.spaceSm
                    TextField {
                        id: searchBox
                        Layout.fillWidth: true
                        placeholderText: "Filter processes by name, command, user, or PID (F3)..."
                        font.family: AsirTheme.fontFamily
                        onTextChanged: top.filter = text
                    }
                    AsirButton { text: "Sort CPU"; primary: top.sortBy === "cpu"; onClicked: top.sortBy = "cpu" }
                    AsirButton { text: "Sort Mem"; primary: top.sortBy === "mem"; onClicked: top.sortBy = "mem" }
                    AsirButton { text: "Sort PID"; primary: top.sortBy === "pid"; onClicked: top.sortBy = "pid" }
                    AsirButton { text: "Sort Name"; primary: top.sortBy === "name"; onClicked: top.sortBy = "name" }
                    AsirButton { text: "End Task (F9)"; enabled: win.selectedPid > 1; onClicked: top.sendSignal(win.selectedPid, 15) }
                    AsirButton { text: "Force Kill"; enabled: win.selectedPid > 1; onClicked: top.sendSignal(win.selectedPid, 9) }
                    AsirButton { text: "Nice +5"; enabled: win.selectedPid > 1; onClicked: top.reniceProcess(win.selectedPid, 5) }
                }

                AsirSurface {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    elevated: true
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: AsirTheme.spaceSm
                        spacing: 4
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text { text: "PID"; Layout.preferredWidth: 64; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                            Text { text: "USER"; Layout.preferredWidth: 96; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                            Text { text: "S"; Layout.preferredWidth: 24; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                            Text { text: "CPU%"; Layout.preferredWidth: 64; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                            Text { text: "MEM MB"; Layout.preferredWidth: 78; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                            Text { text: "THR"; Layout.preferredWidth: 42; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                            Text { text: "NI"; Layout.preferredWidth: 36; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                            Text { text: "COMMAND"; Layout.fillWidth: true; font.family: AsirTheme.fontMono; font.weight: Font.Bold; font.pixelSize: 12; color: AsirTheme.textMuted }
                        }
                        ListView {
                            id: procList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: top.processes
                            delegate: ItemDelegate {
                                required property var modelData
                                width: procList.width
                                height: 28
                                highlighted: win.selectedPid === modelData.pid
                                onClicked: win.selectedPid = modelData.pid
                                contentItem: RowLayout {
                                    spacing: 8
                                    Text { text: modelData.pid; Layout.preferredWidth: 64; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
                                    Text { text: modelData.user; Layout.preferredWidth: 96; elide: Text.ElideRight; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textSecondary }
                                    Text { text: modelData.state; Layout.preferredWidth: 24; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: modelData.state === "R" ? AsirTheme.success : AsirTheme.textMuted }
                                    Text { text: Number(modelData.cpu).toFixed(1); Layout.preferredWidth: 64; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: modelData.cpu > 50 ? AsirTheme.warning : AsirTheme.accent }
                                    Text { text: Number(modelData.memMb).toFixed(1); Layout.preferredWidth: 78; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
                                    Text { text: modelData.threads; Layout.preferredWidth: 42; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textSecondary }
                                    Text { text: modelData.nice; Layout.preferredWidth: 36; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textSecondary }
                                    Text { text: modelData.cmd; Layout.fillWidth: true; elide: Text.ElideRight; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
                                }
                            }
                        }
                    }
                }
            }

            // 1: Performance (Per-Core htop bars + Task Manager history graphs + Disk & Network)
            Flickable {
                clip: true
                contentWidth: width
                contentHeight: perfCol.implicitHeight
                ColumnLayout {
                    id: perfCol
                    width: parent.width
                    spacing: AsirTheme.spaceMd

                    // Live rolling CPU & Memory chart
                    AsirSurface {
                        Layout.fillWidth: true
                        implicitHeight: 160
                        elevated: true
                        Canvas {
                            id: historyChart
                            anchors.fill: parent
                            anchors.margins: AsirTheme.spaceMd
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                function drawSeries(series, strokeColor) {
                                    if (!series || series.length < 2) return;
                                    ctx.beginPath();
                                    ctx.strokeStyle = strokeColor;
                                    ctx.lineWidth = 2;
                                    for (var i = 0; i < series.length; ++i) {
                                        var x = (i / 59.0) * width;
                                        var y = height - (Math.min(100, Math.max(0, series[i])) / 100.0) * (height - 16) - 8;
                                        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                    }
                                    ctx.stroke();
                                }
                                drawSeries(top.cpuHistory, "#3B82F6");
                                drawSeries(top.memHistory, "#10B981");
                            }
                            Connections {
                                target: top
                                function onUpdated() { historyChart.requestPaint(); }
                            }
                        }
                        Text {
                            anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 10
                            text: "Live History (60 samples) — Blue: CPU % · Green: Memory %"
                            font.family: AsirTheme.fontMono; font.pixelSize: 11; color: AsirTheme.textMuted
                        }
                    }

                    // Per-core CPU meters (htop grid)
                    AsirSurface {
                        Layout.fillWidth: true
                        implicitHeight: coreGrid.implicitHeight + 28
                        elevated: true
                        GridLayout {
                            id: coreGrid
                            anchors.fill: parent
                            anchors.margins: AsirTheme.spaceMd
                            columns: 4
                            columnSpacing: AsirTheme.spaceMd
                            rowSpacing: AsirTheme.spaceSm
                            Repeater {
                                model: top.cores
                                delegate: ColumnLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 2
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: modelData.name; font.family: AsirTheme.fontMono; font.pixelSize: 11; color: AsirTheme.textSecondary }
                                        Item { Layout.fillWidth: true }
                                        Text { text: Number(modelData.pct).toFixed(0) + "%"; font.family: AsirTheme.fontMono; font.pixelSize: 11; color: AsirTheme.textPrimary }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; height: 6; radius: 3; color: AsirTheme.glassFillSubtle
                                        Rectangle { width: parent.width * Math.min(1, Number(modelData.pct) / 100.0); height: parent.height; radius: 3; color: modelData.pct > 80 ? AsirTheme.danger : AsirTheme.accent }
                                    }
                                }
                            }
                        }
                    }

                    // Memory details + Disk + Network + GPU
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: AsirTheme.spaceMd
                        rowSpacing: AsirTheme.spaceMd

                        AsirSurface {
                            Layout.fillWidth: true
                            implicitHeight: 160
                            elevated: true
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; spacing: 4
                                Text { text: "Memory & GPU"; font.family: AsirTheme.fontFamily; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                                Text { text: "Used: " + (top.memory.usedGb || 0) + " GiB  ·  Available: " + (top.memory.availGb || 0) + " GiB"; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textSecondary }
                                Text { text: "Cached: " + (top.memory.cachedGb || 0) + " GiB  ·  Buffers: " + (top.memory.buffersGb || 0) + " GiB"; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textSecondary }
                                Text { text: "Swap: " + (top.memory.swapUsedGb || 0) + " / " + (top.memory.swapTotalGb || 0) + " GiB"; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textSecondary }
                                Text { text: "Graphics Tier: " + (top.summary.gpu || "unknown"); font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.accent }
                            }
                        }

                        AsirSurface {
                            Layout.fillWidth: true
                            implicitHeight: 160
                            elevated: true
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; spacing: 4
                                Text { text: "Network Interfaces"; font.family: AsirTheme.fontFamily; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                                Repeater {
                                    model: top.networks
                                    delegate: Text {
                                        required property var modelData
                                        text: modelData.iface + "  RX " + modelData.rxRate + " (" + modelData.rxTotal + ")  TX " + modelData.txRate + " (" + modelData.txTotal + ")"
                                        font.family: AsirTheme.fontMono; font.pixelSize: 11; color: AsirTheme.textSecondary; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                }
                            }
                        }

                        AsirSurface {
                            Layout.fillWidth: true
                            Layout.columnSpan: 2
                            implicitHeight: 140
                            elevated: true
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; spacing: 4
                                Text { text: "Storage & Filesystems"; font.family: AsirTheme.fontFamily; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                                Repeater {
                                    model: top.disks
                                    delegate: Text {
                                        required property var modelData
                                        text: modelData.mount + " (" + modelData.device + ") — " + modelData.used + " / " + modelData.size + " (" + modelData.pct + ", " + modelData.avail + " free)"
                                        font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textSecondary; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 2: Startup
            AsirSurface {
                elevated: true
                ListView {
                    anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; clip: true
                    model: top.startup
                    delegate: ItemDelegate {
                        required property var modelData
                        width: ListView.view.width
                        text: modelData.name + "  —  " + modelData.state + " (" + modelData.kind + ")"
                        font.family: AsirTheme.fontMono
                    }
                }
            }

            // 3: Users
            AsirSurface {
                elevated: true
                ListView {
                    anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; clip: true
                    model: top.users
                    delegate: ItemDelegate {
                        required property var modelData
                        width: ListView.view.width
                        text: modelData.user + "  ·  " + modelData.procs + " processes  ·  " + modelData.memMb + " MB RSS"
                        font.family: AsirTheme.fontMono
                    }
                }
            }

            // 4: Services
            ColumnLayout {
                spacing: AsirTheme.spaceSm
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: win.selectedUnit.length ? ("Selected: " + win.selectedUnit) : "Select a systemd service"; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textMuted; Layout.fillWidth: true }
                    AsirButton { text: "Start"; enabled: win.selectedUnit.length > 0; onClicked: top.serviceAction(win.selectedUnit, "start") }
                    AsirButton { text: "Stop"; enabled: win.selectedUnit.length > 0; onClicked: top.serviceAction(win.selectedUnit, "stop") }
                    AsirButton { text: "Restart"; enabled: win.selectedUnit.length > 0; onClicked: top.serviceAction(win.selectedUnit, "restart") }
                }
                AsirSurface {
                    Layout.fillWidth: true; Layout.fillHeight: true; elevated: true
                    ListView {
                        anchors.fill: parent; anchors.margins: AsirTheme.spaceSm; clip: true
                        model: top.services
                        delegate: ItemDelegate {
                            required property var modelData
                            width: ListView.view.width
                            highlighted: win.selectedUnit === modelData.unit
                            onClicked: win.selectedUnit = modelData.unit
                            text: modelData.unit + "  [" + modelData.active + "/" + modelData.sub + "]  " + modelData.desc
                            font.family: AsirTheme.fontMono
                        }
                    }
                }
            }
        }
    }
}
