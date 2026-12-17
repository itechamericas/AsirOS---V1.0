# AsirOS V1.0 — Native Desktop Environment Implementation Directive

## 1. Context and Continuity

Continue from all previous AsirOS V1.0 engineering instructions, architecture decisions, project documentation, and the Desktop UI/UX Engineering Directive.

This assignment extends the previous instructions and clarifies the intended desktop architecture.

Do not restart the project, discard existing implementations, or unnecessarily redesign completed components.

Read AGENTS.md and inspect the entire existing repository before implementing changes.

## 2. Primary Objective

Design and implement a complete native Linux desktop environment named:

**Asir Desktop Environment (ADE)**

ADE must run directly on Ubuntu 26.04 LTS as a real graphical desktop environment, similar in purpose to:

- KDE Plasma
- GNOME
- COSMIC
- Cinnamon
- XFCE
- Deepin Desktop Environment
- Pantheon
- LXQt

However, ADE must have its own original architecture at the desktop-shell level, visual identity, interaction patterns, system applications, branding, and design system.

ADE must eventually become the default desktop environment of AsirOS V1.0.

The underlying operating system will remain Ubuntu-based, maintaining its Linux kernel, package management, hardware compatibility, system services, and application ecosystem.

## 3. Mandatory Native Desktop Requirements

ADE must be:

- A real Linux desktop environment.
- Installable on Ubuntu.
- Selectable as a graphical login session.
- Capable of running native Linux applications.
- Compatible with standard Ubuntu system services.
- Integrated with actual hardware and system resources.
- Capable of managing real application windows.
- Capable of launching actual installed applications.
- Packaged using native Debian packages.
- Usable without requiring a web browser.

ADE must NOT be:

- A website simulating an operating system.
- An Electron-based desktop simulation.
- A React dashboard pretending to be a desktop.
- A static graphical mockup.
- A collection of nonfunctional UI components.
- A simple wallpaper and icon modification of KDE or GNOME.
- A replacement for the Linux kernel.
- A graphical application that merely opens inside another desktop environment as its final implementation.

The finished product must provide an actual Linux graphical desktop session.

## 4. Engineering Roles

Operate as a multidisciplinary engineering team consisting of:

- Principal Linux Desktop Architect
- Senior Linux Systems Engineer
- Senior Qt/QML Engineer
- Senior Wayland Engineer
- Senior Compositor Engineer
- Senior C++ Engineer
- Senior Rust Engineer
- Senior UI/UX Designer
- Senior Product Designer
- Senior Graphics Engineer
- Senior Motion Designer
- Senior Cybersecurity Engineer
- Senior Accessibility Engineer
- Senior Performance Engineer
- Senior Debian Packaging Engineer
- Senior DevOps Engineer
- Senior QA Engineer

Use specialized subagents where available.

## 5. Technical Foundation

Evaluate the following technologies against the existing AsirOS architecture and the installed Ubuntu release:

- Qt 6
- Qt Quick
- QML
- C++
- Rust
- Wayland
- XWayland
- KWin
- wlroots
- Qt Wayland Compositor
- Mesa
- DRM/KMS
- EGL
- OpenGL
- D-Bus
- systemd
- NetworkManager
- PipeWire
- WirePlumber
- Polkit
- PAM
- UPower
- UDisks2
- XDG Desktop Portals
- FreeDesktop.org specifications

Prefer mature and maintained infrastructure.

Evaluate whether KWin or another maintained compositor can support the original ADE shell without requiring a complete compositor implementation from scratch.

Do not assume that KDE Plasma itself must be installed to use KDE-related graphical infrastructure.

Document all required dependencies, integration limitations, licensing obligations, and compatibility requirements.

## 6. Original Visual Identity

Continue using the design principles established in the previous Desktop UI/UX Engineering Directive.

Study and learn from:

- macOS for refinement and consistency.
- KDE Plasma for flexibility.
- GNOME for clean workflows.
- COSMIC for productivity and modularity.
- Deepin for elegant visual presentation.
- elementary OS for application consistency.
- Windows 11 for multitasking and window organization.

Use these as inspiration only.

Do not clone another operating system's desktop layout, logos, icons, wallpapers, window controls, or recognizable visual identity.

Develop an original visual language exclusively for AsirOS.

The desktop should feel modern, premium, professional, intelligent, elegant, and responsive.

Create the Asir Design System as a reusable native Qt/QML component library.

Maintain consistent typography, iconography, colors, spacing, elevation, animation, window decorations, and accessibility throughout the desktop environment.

## 7. Signature AsirOS Experience

Develop unique desktop features that distinguish ADE from existing desktop environments.

Evaluate and implement original concepts such as:

### Asir Command Center

A unified productivity interface that combines application discovery, system search, workspace navigation, and contextual actions.

### Asir Flow

An intelligent workspace management system that allows users to organize applications and windows around tasks and projects.

### Asir Edge

A customizable contextual desktop panel that provides quick access to system controls, notifications, running applications, and productivity tools.

### Asir Adaptive

A desktop personalization system that adapts layouts, visual density, and graphical effects to screen size, hardware capability, and user preferences.

### Asir Focus

A distraction-free productivity mode that manages notifications, workspace visibility, and unnecessary visual elements.

These are proposed concepts. Evaluate and refine them based on actual usability and implementation feasibility.

Do not introduce unnecessary features simply to make the desktop appear different.

## 8. Native Desktop Components

Implement the following as modular components of the desktop session:

- Desktop shell
- Desktop background and wallpaper management
- Application launcher
- Application dock or original navigation component
- System tray
- System status panel
- Notification center
- Quick settings
- Workspace manager
- Window management integration
- Universal search
- Desktop context menus
- Keyboard shortcuts
- Touchpad gestures
- Display management
- Session management
- Clipboard management
- Power management
- Screenshot and screen recording
- Accessibility controls
- Lock screen
- Login experience

Each component must communicate with actual Linux services and APIs.

For example:

- Network controls must communicate with NetworkManager.
- Volume controls must communicate with PipeWire or supported audio interfaces.
- Battery information must use UPower or appropriate system interfaces.
- Application launching must support standard Linux desktop entries.
- Disk management must use UDisks2 or approved system interfaces.
- Privileged operations must use appropriate Polkit authorization.
- Notifications must support standard desktop notification protocols.

Never use fabricated system information or nonfunctional controls in production interfaces.

## 9. Graphical Session Integration

ADE must integrate with Linux display managers and graphical login sessions.

Implement the appropriate components, including:

- Desktop session executable.
- Wayland session initialization.
- Session lifecycle management.
- Environment variable configuration.
- Application startup management.
- Required user-level systemd services.
- Desktop session registration.
- XDG environment integration.
- Compositor initialization.
- Graceful logout and shutdown.
- Session crash recovery where practical.

Create an ADE session entry under the appropriate system location, such as:

    /usr/share/wayland-sessions/asiros.desktop

The user must eventually be able to select Asir Desktop Environment from a compatible graphical login manager.

Evaluate SDDM, LightDM, and other maintained display managers based on compatibility with the selected graphical architecture.

Do not replace an existing display manager without authorization.

## 10. Application Compatibility

ADE must support ordinary Linux graphical applications, including:

- Firefox
- Chromium
- Google Chrome
- Visual Studio Code
- LibreOffice
- VLC
- GIMP
- Blender
- Qt applications
- GTK applications
- Electron applications
- Flatpak applications
- AppImage applications
- XWayland applications
- Ubuntu-compatible DEB applications

Maintain compatibility with APT and DPKG.

Support standard Linux application menu entries, MIME associations, file selection dialogs, notifications, clipboard operations, and desktop portals.

Do not require third-party applications to adopt the Asir Design System to function correctly.

## 11. Native AsirOS Application Suite

Continue implementing the original native applications defined in the previous prompt:

- Asir Files
- Asir Settings
- Asir Store
- Asir Terminal
- Asir Security Center
- Asir Monitor
- Asir Update
- Asir Connect
- Asir Disks
- Asir Backup
- Asir Editor
- Asir Screenshot
- Asir Calculator
- Asir Welcome
- Asir Installer
- Asir Diagnostics

Use mature underlying engines and libraries where appropriate.

Create original user interfaces without unnecessarily rewriting reliable filesystem, networking, package management, or authentication infrastructure.

Every native application must use the shared Asir Design System.

## 12. Ubuntu Installation and Packaging

Develop ADE as an independently installable desktop environment for Ubuntu.

Create native Debian packages with a modular structure.

Proposed package names:

    asiros-desktop
    asiros-desktop-core
    asiros-shell
    asiros-session
    asiros-compositor-integration
    asiros-design-system
    asiros-settings
    asiros-files
    asiros-terminal
    asiros-store
    asiros-monitor
    asiros-security
    asiros-notifications
    asiros-launcher
    asiros-control-center
    asiros-wallpapers
    asiros-icons
    asiros-themes

The eventual installation experience should support a command such as:

    sudo apt install asiros-desktop

This is a target installation command, not an existing package claim.

Develop the required package metadata, dependency declarations, build procedures, installation scripts, removal procedures, and repository infrastructure.

Ensure that ADE can be installed and removed safely without damaging the underlying Ubuntu operating system.

## 13. Repository Integration

Inspect and preserve the current AsirOS repository structure.

Organize desktop-related components into suitable directories such as:

    desktop/
        shell/
        session/
        compositor/
        command-center/
        launcher/
        dock/
        panels/
        workspaces/
        notifications/
        control-hub/
        window-management/
        lockscreen/
        design-system/
        services/
        portals/
        plugins/
        themes/
        icons/
        wallpapers/

    applications/
        files/
        settings/
        terminal/
        store/
        monitor/
        security/
        connect/
        update/

    packages/
        asiros-desktop/
        asiros-shell/
        asiros-session/
        asiros-design-system/

    tests/
        desktop/
        integration/
        accessibility/
        performance/
        security/

Adapt this proposed structure to the existing project rather than creating unnecessary duplicate directories.

## 14. Hyper-V Compatibility

Our current development environment is:

- Operating system: Ubuntu 26.04 LTS
- Hypervisor: Microsoft Hyper-V
- Host operating system: Windows
- Hostname: asiros-v1-0
- Project: AsirOS - V1.0
- Architecture: x86_64
- Development IDE: Grok Build via Remote SSH
- Project directory: /home/asir/projects/AsirOS - V1.0

We currently use one Ubuntu virtual machine.

Ensure ADE supports:

- Virtualized graphics environments.
- Software rendering where required.
- Limited GPU acceleration.
- Common virtual display resolutions.
- Dynamic screen resizing where supported.
- Keyboard and mouse integration.
- Low-resource graphical configurations.

Detect graphical capabilities before enabling advanced visual effects.

Do not assume dedicated GPU access.

Do not create additional virtual machines without authorization.

## 15. Performance and Reliability

ADE must be lightweight and responsive.

Establish measurable targets for:

- Idle memory usage
- Idle CPU usage
- Desktop startup time
- Application launch time
- Window rendering performance
- Animation responsiveness
- GPU utilization
- Background service utilization
- Session stability

Provide configurable animation, transparency, blur, and graphical effects.

Implement a low-resource rendering mode suitable for virtual machines and older computers.

Never fabricate benchmark results.

## 16. Security Requirements

Follow all previously established AsirOS cybersecurity requirements.

Never run the entire desktop session as root.

Implement:

- Least-privilege architecture.
- Secure authentication.
- Polkit authorization.
- Privacy-aware notifications.
- Safe application launching.
- Secure screen locking.
- Secure package installation.
- Input validation.
- Protected credential handling.
- Permission-aware system settings.
- Wayland security boundaries.
- Appropriate desktop portal permissions.

Do not disable security controls to resolve graphical compatibility issues.

Do not introduce unnecessary network services or privileged background processes.

## 17. Implementation Milestones

### Milestone 1 — Environment Assessment

Inspect Ubuntu, graphics capabilities, existing dependencies, current repository implementation, and available desktop technologies.

### Milestone 2 — Native Graphical Prototype

Build an executable Qt/QML desktop-shell prototype using real native Linux graphical components.

Implement the Asir Design System and demonstrate original visual concepts.

### Milestone 3 — Functional Desktop Session

Establish compositor integration, session initialization, graphical login compatibility, and real Linux application launching.

### Milestone 4 — Core Desktop Functionality

Implement workspace management, window management, launcher, navigation panels, notifications, system controls, and desktop personalization.

### Milestone 5 — Native Applications

Develop and integrate the essential AsirOS application suite.

### Milestone 6 — System Integration

Connect desktop components to actual Ubuntu system services and standard Linux desktop protocols.

### Milestone 7 — Packaging

Create installable native DEB packages and the asiros-desktop metapackage.

### Milestone 8 — Quality Assurance

Test graphical functionality, security, performance, accessibility, application compatibility, and session reliability.

### Milestone 9 — AsirOS Integration

Integrate ADE into the AsirOS ISO build process and establish it as the default desktop environment for the final distribution.

## 18. Engineering Execution Rules

Actively implement the project.

Do not stop after creating plans, screenshots, documentation, or mockups.

Use available tools to:

- Inspect existing files.
- Write production-quality code.
- Create native graphical components.
- Compile implementations.
- Execute approved commands.
- Install authorized dependencies.
- Run automated tests.
- Resolve compilation errors.
- Fix graphical issues.
- Verify system integrations.
- Create installable packages.
- Maintain Git version control.

Request authorization before modifying critical host configuration, installing a system-wide desktop session, replacing display managers, or performing potentially disruptive operations.

Maintain the existing SSH connection and protect the running Ubuntu development environment.

Do not claim successful graphical testing if no graphical test environment was available.

## 19. Immediate Assignment

Begin by inspecting the current AsirOS implementation and the previous desktop engineering work.

Determine the most appropriate technical architecture for a real native desktop environment running on Ubuntu 26.04 LTS.

Then proceed with:

1. Desktop architecture validation.
2. Graphics and Hyper-V capability assessment.
3. Qt/QML and compositor dependency evaluation.
4. Original Asir Design System implementation.
5. Native desktop shell implementation.
6. Functional graphical prototype.
7. Real application launcher integration.
8. Desktop session registration preparation.
9. Native Debian package structure.
10. Continuous compilation, testing, and documentation.

The first functional target is a native ADE graphical session that can launch real Linux applications, manage windows, display actual system information, and provide an original AsirOS desktop experience.

Our objective is to build a desktop environment comparable in purpose to KDE Plasma, GNOME, and COSMIC, but uniquely identifiable as AsirOS.

Ubuntu provides the operating system foundation.

ADE provides the original graphical desktop experience.

AsirOS V1.0 combines both into a complete, modern Linux operating system.

Begin implementation now.
