import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 780
    height: 500
    minimumWidth: 600
    minimumHeight: 400
    title: "Asir Security Center — AsirOS 1.0"
    color: AsirTheme.canvas

    readonly property var checks: [
        { section: "security",   key: "firewall",           title: "nftables Firewall (OWASP)",        desc: "Default-deny inbound packet filtering (nftables.service)" },
        { section: "security",   key: "apparmor",           title: "AppArmor MAC (OWASP)",             desc: "Mandatory Access Control kernel enforcement" },
        { section: "security",   key: "hardening",          title: "Kernel Sysctl Hardening (OWASP)",  desc: "AsirOS sysctl profile with kptr_restrict=2" },
        { section: "security",   key: "wayland",            title: "Wayland Isolation (OWASP)",        desc: "Per-client input and framebuffer isolation" },
        { section: "compliance", key: "zeroTelemetry",      title: "Zero Telemetry (GDPR)",            desc: "No analytics, phone-home, or tracking in ADE or installer" },
        { section: "compliance", key: "luksEncryption",     title: "LUKS2 Disk Encryption (GDPR)",     desc: "Full-disk encryption at rest (crypto_LUKS)" },
        { section: "compliance", key: "auditd",             title: "Security Audit Log (SOC 2)",       desc: "auditd kernel and privilege event logging" },
        { section: "compliance", key: "unattendedUpgrades", title: "Automated Patching (SOC 2)",       desc: "unattended-upgrades security update service" }
    ]

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceLg
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "Asir Security Center"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: sec.available
                          ? "Live security posture read from systemd, AppArmor, sysctl, and session environment"
                          : "Live security status unavailable (/usr/libexec/asiros-system not reachable)"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontCaption
                    color: AsirTheme.textMuted
                }
            }
            AsirButton {
                text: "Recheck"
                primary: true
                onClicked: sec.refresh()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: AsirTheme.spaceMd

            Repeater {
                model: win.checks
                delegate: AsirSurface {
                    required property var modelData
                    readonly property bool ok: sec.available && (modelData.section === "compliance" ? sec.compliance[modelData.key] : sec.security[modelData.key]) === true
                    Layout.fillWidth: true
                    implicitHeight: 74
                    elevated: true
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: AsirTheme.spaceLg
                        spacing: AsirTheme.spaceMd
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: modelData.title
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: AsirTheme.fontHeading
                                font.weight: Font.DemiBold
                                color: AsirTheme.textPrimary
                            }
                            Text {
                                text: modelData.desc
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: AsirTheme.fontCaption
                                color: AsirTheme.textSecondary
                            }
                        }
                        Text {
                            text: !sec.available ? "Unknown" : (ok ? "Active" : "Attention")
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: AsirTheme.fontBody
                            font.weight: Font.DemiBold
                            color: !sec.available ? AsirTheme.textMuted : (ok ? AsirTheme.success : AsirTheme.warning)
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
