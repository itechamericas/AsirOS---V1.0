/* AsirOS 1.0 — installation slideshow shown while Calamares copies the system.
 * Copyright 2026 AsirOS Project Contributors
 * SPDX-License-Identifier: Apache-2.0
 */
import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    Timer {
        interval: 8000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Rectangle {
        anchors.fill: parent
        color: "#0B101B"
        z: -1
    }

    Slide {
        Image {
            id: logo1
            source: "file:///usr/share/pixmaps/asiros-logo-dark.svg"
            width: 160; height: 160
            sourceSize.width: 160; sourceSize.height: 160
            fillMode: Image.PreserveAspectFit
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 40
        }
        Text {
            anchors.top: logo1.bottom; anchors.topMargin: 24
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "#F1F5F9"; font.pixelSize: 22
            text: qsTr("Welcome to AsirOS 1.0 (Dawn)")
        }
    }

    Slide {
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "#F1F5F9"; font.pixelSize: 18
            text: qsTr("Secure by default: a default-deny firewall, AppArmor confinement and automatic security updates are already on.")
        }
    }

    Slide {
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "#F1F5F9"; font.pixelSize: 18
            text: qsTr("Compatible with Ubuntu: install software with APT and DPKG, just as on Ubuntu LTS.")
        }
    }

    Slide {
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "#F1F5F9"; font.pixelSize: 18
            text: qsTr("Private by default: no telemetry, and this installer makes no network requests.")
        }
    }

    function onActivate() { presentation.currentSlide = 0; }
    function onLeave() { }
}
