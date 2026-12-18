cmake_minimum_required(VERSION 3.24)
project(asiros_shell_native VERSION 1.0.0 LANGUAGES CXX)

# AsirOS native QML module: a real pseudo-terminal running the user's login
# shell (TerminalSession), live system facts (SystemStatus) and compositor blur
# for the shell's own surfaces (WindowEffects), exposed as `import AsirOS 1.0`
# to the Asir Desktop Environment shell. asiros-shell-bin is the program that
# runs the shell QML (see src/main.cpp).

include(GNUInstallDirs)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick Network DBus)
find_package(KF6WindowSystem 6.0 REQUIRED)
qt_standard_project_setup(REQUIRES 6.8)

set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")

qt_add_qml_module(asiros_shell_native
    URI AsirOS
    VERSION 1.0
    SOURCES
        src/terminalsession.h
        src/terminalsession.cpp
        src/systemstatus.h
        src/systemstatus.cpp
        src/windoweffects.h
        src/windoweffects.cpp
        src/desktoptools.h
        src/desktoptools.cpp
        src/notificationserver.h
        src/notificationserver.cpp
)

# The generated QML type registration includes the headers by name.
target_include_directories(asiros_shell_native PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")

target_link_libraries(asiros_shell_native PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::Network
    Qt6::DBus
    KF6::WindowSystem
)

# The shell program. It finds the AsirOS module through the QML import path like any client.
qt_add_executable(asiros-shell-bin src/main.cpp)
target_link_libraries(asiros-shell-bin PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)
install(TARGETS asiros-shell-bin RUNTIME DESTINATION "${CMAKE_INSTALL_LIBEXECDIR}")

# Install the QML plugin together with the core library it links against. Both
# resolve each other through $ORIGIN, so no ldconfig entry is needed.
set(ASIROS_QML_INSTALL_DIR "${CMAKE_INSTALL_LIBDIR}/qt6/qml/AsirOS")
set_target_properties(asiros_shell_native asiros_shell_nativeplugin PROPERTIES
    INSTALL_RPATH "\$ORIGIN"
    BUILD_WITH_INSTALL_RPATH OFF)
install(TARGETS asiros_shell_native asiros_shell_nativeplugin
        LIBRARY DESTINATION "${ASIROS_QML_INSTALL_DIR}")
install(FILES "${CMAKE_BINARY_DIR}/qml/AsirOS/qmldir"
              "${CMAKE_BINARY_DIR}/qml/AsirOS/asiros_shell_native.qmltypes"
        DESTINATION "${ASIROS_QML_INSTALL_DIR}")

# Optional: the AsirOS window decoration (traffic-light title bars). Built when the KWin
# decoration API is available (libkdecorations3-dev, KWin 6.3+); otherwise KWin keeps Breeze.
find_package(KDecoration3 QUIET)
find_package(KF6CoreAddons QUIET)
if(KDecoration3_FOUND AND KF6CoreAddons_FOUND)
    add_subdirectory(decoration)
else()
    message(STATUS "KDecoration3 not found: skipping the AsirOS window decoration")
endif()
