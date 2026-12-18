# AsirOS window title bars: KWin decoration plugin "org.asiros.decoration" (traffic-light buttons).
add_library(org.asiros.decoration MODULE asirdecoration.cpp asiros.json)
set_target_properties(org.asiros.decoration PROPERTIES PREFIX "")
# The KDecoration3 headers use C++20 (defaulted comparison operators).
target_compile_features(org.asiros.decoration PRIVATE cxx_std_20)
# Rounded window corners (Decoration::setBorderRadius) exist from KDecoration3 6.4; Debian 13
# ships 6.3, where only the title bar's own corners are rounded.
if(KDecoration3_VERSION VERSION_GREATER_EQUAL 6.4)
    target_compile_definitions(org.asiros.decoration PRIVATE ASIR_HAVE_BORDER_RADIUS=1)
else()
    target_compile_definitions(org.asiros.decoration PRIVATE ASIR_HAVE_BORDER_RADIUS=0)
endif()
target_link_libraries(org.asiros.decoration PRIVATE
    Qt6::Core
    Qt6::Gui
    KDecoration3::KDecoration
    KF6::CoreAddons
)
install(TARGETS org.asiros.decoration
        LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}/qt6/plugins/org.kde.kdecoration3")
