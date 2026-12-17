cmake_minimum_required(VERSION 3.22)
project(asir-diagnostics VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.4 REQUIRED COMPONENTS Core Gui Quick QuickControls2)

qt_standard_project_setup()

qt_add_executable(asir-diagnostics
    src/main.cpp
)

qt_add_qml_module(asir-diagnostics
    URI AsirDiagnostics
    VERSION 1.0
    RESOURCE_PREFIX "/"
    QML_FILES
        qml/Main.qml
)

target_link_libraries(asir-diagnostics PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
)

install(TARGETS asir-diagnostics RUNTIME DESTINATION bin)
install(FILES asir-diagnostics.desktop DESTINATION share/applications)
