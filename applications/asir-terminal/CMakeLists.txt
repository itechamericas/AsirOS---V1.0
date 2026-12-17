cmake_minimum_required(VERSION 3.22)
project(asir-terminal VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.4 REQUIRED COMPONENTS Core Gui Quick QuickControls2)

qt_standard_project_setup()

qt_add_executable(asir-terminal
    src/main.cpp
    src/terminalsession.cpp
    src/terminalsession.h
)

qt_add_qml_module(asir-terminal
    URI AsirTerminal
    VERSION 1.0
    RESOURCE_PREFIX "/"
    QML_FILES
        qml/Main.qml
)

target_link_libraries(asir-terminal PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
    util
)

install(TARGETS asir-terminal RUNTIME DESTINATION bin)
install(FILES asir-terminal.desktop DESTINATION share/applications)
