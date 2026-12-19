/* AsirOS 1.0 — Modern Fusion installation slideshow shown while Calamares installs the system.
 * Copyright 2026 AsirOS Project Contributors
 * SPDX-License-Identifier: Apache-2.0
 */
import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: presentation

    readonly property int slideCount: 6

    Timer {
        interval: 9000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    // Layered Fusion Midnight backdrop
    Rectangle {
        anchors.fill: parent
        z: -2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#070B14" }
            GradientStop { position: 0.55; color: "#0D1526" }
            GradientStop { position: 1.0; color: "#08101E" }
        }
    }

    Image {
        anchors.fill: parent
        z: -1
        source: "file:///usr/share/backgrounds/asiros/asir-night.svg"
        fillMode: Image.PreserveAspectCrop
        opacity: 0.42
    }

    // Subtle dark scrim for guaranteed WCAG text contrast
    Rectangle {
        anchors.fill: parent
        z: -1
        color: "#52070B14"
    }

    // Slide 1: Welcome to AsirOS 1.0 (Fusion)
    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 72, 680)
            height: 360
            radius: 22
            color: "#D60F172A"
            border.width: 1
            border.color: "#3360A5FA"

            Column {
                anchors.centerIn: parent
                width: parent.width - 64
                spacing: 18

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 108; height: 108; radius: 28
                    color: "#1F2563EB"
                    border.width: 1
                    border.color: "#5560A5FA"

                    Image {
                        anchors.centerIn: parent
                        source: "file:///usr/share/pixmaps/asiros-logo-dark.svg"
                        width: 76; height: 76
                        sourceSize: Qt.size(152, 152)
                        fillMode: Image.PreserveAspectFit
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#F8FAFC"
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                    text: qsTr("Welcome to AsirOS 1.0 — Fusion")
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#CBD5E1"
                    font.pixelSize: 15
                    lineHeight: 1.4
                    text: qsTr("A fast, modern Linux desktop built on Ubuntu LTS with the native Asir Desktop Environment (ADE).")
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    Repeater {
                        model: [qsTr("Wayland Native"), qsTr("Ubuntu LTS Base"), qsTr("Open Source")]
                        delegate: Rectangle {
                            height: 28
                            width: badgeTxt.implicitWidth + 24
                            radius: 14
                            color: "#2238BDF8"
                            border.width: 1
                            border.color: "#5538BDF8"
                            Text {
                                id: badgeTxt
                                anchors.centerIn: parent
                                color: "#BAE6FD"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                text: modelData
                            }
                        }
                    }
                }
            }
        }
    }

    // Slide 2: Asir Fusion Desktop & Themes
    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 72, 680)
            height: 360
            radius: 22
            color: "#D60F172A"
            border.width: 1
            border.color: "#3360A5FA"

            Column {
                anchors.centerIn: parent
                width: parent.width - 64
                spacing: 18

                // Stylized Fusion Desktop preview graphic
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 340; height: 150; radius: 14
                    color: "#0B1120"
                    border.width: 1
                    border.color: "#4494A3B8"

                    // Top bar
                    Rectangle {
                        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                        anchors.margins: 8; height: 16; radius: 6
                        color: "#3338BDF8"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.leftMargin: 8
                            spacing: 6
                            Rectangle { width: 22; height: 8; radius: 4; color: "#38BDF8" }
                            Rectangle { width: 16; height: 8; radius: 4; color: "#475569" }
                            Rectangle { width: 16; height: 8; radius: 4; color: "#475569" }
                        }
                    }

                    // Split tiled windows (Asir Snap)
                    Rectangle {
                        x: 14; y: 32; width: 152; height: 86; radius: 8
                        color: "#1E293B"; border.width: 1; border.color: "#475569"
                        Row {
                            x: 8; y: 7; spacing: 4
                            Rectangle { width: 7; height: 7; radius: 4; color: "#FF5F57" }
                            Rectangle { width: 7; height: 7; radius: 4; color: "#FEBC2E" }
                            Rectangle { width: 7; height: 7; radius: 4; color: "#28C840" }
                        }
                        Rectangle { x: 10; y: 24; width: 96; height: 8; radius: 4; color: "#38BDF8"; opacity: 0.7 }
                        Rectangle { x: 10; y: 38; width: 126; height: 6; radius: 3; color: "#64748B" }
                        Rectangle { x: 10; y: 50; width: 110; height: 6; radius: 3; color: "#475569" }
                    }
                    Rectangle {
                        x: 174; y: 32; width: 152; height: 86; radius: 8
                        color: "#1E293B"; border.width: 1; border.color: "#38BDF8"
                        Row {
                            x: 8; y: 7; spacing: 4
                            Rectangle { width: 7; height: 7; radius: 4; color: "#FF5F57" }
                            Rectangle { width: 7; height: 7; radius: 4; color: "#FEBC2E" }
                            Rectangle { width: 7; height: 7; radius: 4; color: "#28C840" }
                        }
                        Rectangle { x: 10; y: 24; width: 132; height: 50; radius: 6; color: "#0F172A" }
                    }

                    // Floating adaptive dock
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                        width: 160; height: 18; radius: 9
                        color: "#4438BDF8"
                        Row {
                            anchors.centerIn: parent; spacing: 8
                            Repeater {
                                model: ["#38BDF8", "#818CF8", "#34D399", "#F59E0B", "#F472B6"]
                                delegate: Rectangle { width: 10; height: 10; radius: 3; color: modelData }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#F8FAFC"
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    text: qsTr("Asir Fusion Desktop & Adaptive Taskbar")
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#CBD5E1"
                    font.pixelSize: 15
                    lineHeight: 1.4
                    text: qsTr("Switch effortlessly between 5 curated Fusion themes, snap windows with one click, and move the taskbar to any screen edge.")
                }
            }
        }
    }

    // Slide 3: Asir Spaces & Frosted Overview
    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 72, 680)
            height: 360
            radius: 22
            color: "#D60F172A"
            border.width: 1
            border.color: "#3360A5FA"

            Column {
                anchors.centerIn: parent
                width: parent.width - 64
                spacing: 20

                // Workspace pills visual
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12
                    Repeater {
                        model: [
                            { name: qsTr("Work"), active: true },
                            { name: qsTr("Dev"), active: false },
                            { name: qsTr("Learn"), active: false },
                            { name: qsTr("Personal"), active: false }
                        ]
                        delegate: Rectangle {
                            width: 104; height: 74; radius: 14
                            color: modelData.active ? "#2B2563EB" : "#1E293B"
                            border.width: modelData.active ? 2 : 1
                            border.color: modelData.active ? "#60A5FA" : "#334155"
                            Column {
                                anchors.centerIn: parent; spacing: 8
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 4
                                    Rectangle { width: 26; height: 18; radius: 4; color: modelData.active ? "#60A5FA" : "#475569" }
                                    Rectangle { width: 18; height: 18; radius: 4; color: modelData.active ? "#38BDF8" : "#334155" }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    color: modelData.active ? "#FFFFFF" : "#94A3B8"
                                    font.pixelSize: 12; font.weight: Font.DemiBold
                                    text: modelData.name
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#F8FAFC"
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    text: qsTr("Asir Spaces & Frosted Overview")
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#CBD5E1"
                    font.pixelSize: 15
                    lineHeight: 1.4
                    text: qsTr("Keep projects organized across dedicated workspaces. Press Meta+W or hit the top-left corner for a live frosted-glass window overview.")
                }
            }
        }
    }

    // Slide 4: Native Apps & Ubuntu Compatibility
    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 72, 680)
            height: 360
            radius: 22
            color: "#D60F172A"
            border.width: 1
            border.color: "#3360A5FA"

            Column {
                anchors.centerIn: parent
                width: parent.width - 64
                spacing: 20

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 14
                    Repeater {
                        model: [
                            { title: qsTr("Files"),    accent: "#38BDF8" },
                            { title: qsTr("Terminal"), accent: "#34D399" },
                            { title: qsTr("Store"),    accent: "#818CF8" },
                            { title: qsTr("Settings"), accent: "#F59E0B" }
                        ]
                        delegate: Rectangle {
                            width: 100; height: 86; radius: 16
                            color: "#1E293B"
                            border.width: 1
                            border.color: "#334155"
                            Column {
                                anchors.centerIn: parent; spacing: 8
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 34; height: 34; radius: 10
                                    color: modelData.accent; opacity: 0.9
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    color: "#E2E8F0"; font.pixelSize: 12; font.weight: Font.Medium
                                    text: modelData.title
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#F8FAFC"
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    text: qsTr("Native Apps & Full Ubuntu Compatibility")
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#CBD5E1"
                    font.pixelSize: 15
                    lineHeight: 1.4
                    text: qsTr("Enjoy fast native apps alongside thousands of Ubuntu packages via APT, DPKG, and Discover — everything you need works out of the box.")
                }
            }
        }
    }

    // Slide 5: Security & Privacy by Default
    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 72, 680)
            height: 360
            radius: 22
            color: "#D60F172A"
            border.width: 1
            border.color: "#3334D399"

            Column {
                anchors.centerIn: parent
                width: parent.width - 64
                spacing: 18

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12
                    Repeater {
                        model: [qsTr("UFW Firewall"), qsTr("AppArmor"), qsTr("LUKS2 Ready"), qsTr("Zero Telemetry")]
                        delegate: Rectangle {
                            height: 34
                            width: secTxt.implicitWidth + 28
                            radius: 17
                            color: "#2210B981"
                            border.width: 1
                            border.color: "#5534D399"
                            Text {
                                id: secTxt
                                anchors.centerIn: parent
                                color: "#A7F3D0"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                text: "✓  " + modelData
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#F8FAFC"
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    text: qsTr("Secure & Private by Default")
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#CBD5E1"
                    font.pixelSize: 15
                    lineHeight: 1.4
                    text: qsTr("A default-deny firewall, AppArmor confinement, and unattended security updates are enabled automatically. This installer makes zero network requests.")
                }
            }
        }
    }

    // Slide 6: Ready for First Boot
    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 72, 680)
            height: 360
            radius: 22
            color: "#D60F172A"
            border.width: 1
            border.color: "#3360A5FA"

            Column {
                anchors.centerIn: parent
                width: parent.width - 64
                spacing: 16

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#38BDF8"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    text: qsTr("FINISHING INSTALLATION")
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#F8FAFC"
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                    text: qsTr("Almost Ready to Start")
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#CBD5E1"
                    font.pixelSize: 15
                    lineHeight: 1.45
                    text: qsTr("When installation completes, reboot into your new AsirOS Fusion desktop. Open Quick Settings to try Atmosphere themes, Easy Mode, and Asir Snap.")
                }
            }
        }
    }

    // Interactive slide indicator dots
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        spacing: 8
        z: 10

        Repeater {
            model: presentation.slideCount
            delegate: Rectangle {
                width: presentation.currentSlide === index ? 24 : 8
                height: 8
                radius: 4
                color: presentation.currentSlide === index ? "#38BDF8" : "#475569"
                Behavior on width { NumberAnimation { duration: 180 } }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: presentation.currentSlide = index
                }
            }
        }
    }

    function onActivate() { presentation.currentSlide = 0; }
    function onLeave() { }
}
