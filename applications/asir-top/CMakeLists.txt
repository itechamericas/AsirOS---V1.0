cmake_minimum_required(VERSION 3.22)
project(asir-top VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.4 REQUIRED COMPONENTS Core Gui Quick QuickControls2)

qt_standard_project_setup()

qt_add_executable(asir-top
    src/main.cpp
)

qt_add_qml_module(asir-top
    URI AsirTop
    VERSION 1.0
    RESOURCE_PREFIX "/"
    QML_FILES
        qml/Main.qml
)

target_link_libraries(asir-top PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
)

install(TARGETS asir-top RUNTIME DESTINATION bin)
install(FILES asir-top.desktop DESTINATION share/applications)
install(CODE "execute_process(COMMAND ${CMAKE_COMMAND} -E create_symlink asir-top \$ENV{DESTDIR}\${CMAKE_INSTALL_PREFIX}/bin/asirtop)")
