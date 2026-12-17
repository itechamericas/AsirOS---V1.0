cmake_minimum_required(VERSION 3.24)
project(asiros_shell_native VERSION 1.0.0 LANGUAGES CXX)

# AsirOS native QML module: a real pseudo-terminal running the user's login
# shell (TerminalSession) and live system facts (SystemStatus), exposed as
# `import AsirOS 1.0` to the Asir Desktop Environment shell.

include(GNUInstallDirs)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick Network)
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
)

# The generated QML type registration includes the headers by name.
target_include_directories(asiros_shell_native PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")

target_link_libraries(asiros_shell_native PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::Network
)

set(ASIROS_QML_INSTALL_DIR "${CMAKE_INSTALL_LIBDIR}/qt6/qml/AsirOS")
install(DIRECTORY "${CMAKE_BINARY_DIR}/qml/AsirOS/"
        DESTINATION "${ASIROS_QML_INSTALL_DIR}"
        FILES_MATCHING PATTERN "*.so" PATTERN "qmldir" PATTERN "*.qmltypes")
