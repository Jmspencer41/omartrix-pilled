cmake_minimum_required(VERSION 3.21)
project(omartrix-studio LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

find_package(Qt6 REQUIRED COMPONENTS Core Gui Network Qml Quick QuickControls2 DBus Test)

# The live preview runs the wallpaper engine's own shader and character sets. Copy them
# from ../engine whenever it is present, so the preview can never drift from the wallpaper.
foreach(shared rain.frag.qsb glyphsets.js)
  if(EXISTS ${CMAKE_SOURCE_DIR}/../engine/${shared})
    configure_file(${CMAKE_SOURCE_DIR}/../engine/${shared} ${CMAKE_SOURCE_DIR}/src/${shared} COPYONLY)
  endif()
endforeach()

# Everything but main.cpp, shared by the app and the tests, so each source
# compiles once and a new file in src/ needs no line here.
file(GLOB omartrix-studio_sources CONFIGURE_DEPENDS src/*.cpp src/*.h)
list(REMOVE_ITEM omartrix-studio_sources ${CMAKE_SOURCE_DIR}/src/main.cpp)
add_library(omartrix-studio_core STATIC ${omartrix-studio_sources})
target_include_directories(omartrix-studio_core PUBLIC src)
target_link_libraries(omartrix-studio_core PUBLIC
  Qt6::Core Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::DBus)
target_compile_options(omartrix-studio_core PUBLIC -Wall -Wextra)

add_executable(omartrix-studio src/main.cpp src/resources.qrc)
target_link_libraries(omartrix-studio PRIVATE omartrix-studio_core)

# The tests load the real Main.qml, so they carry the resources too.
enable_testing()
add_executable(omartrix-studio_tests tests/omartrix-studio_tests.cpp src/resources.qrc)
target_link_libraries(omartrix-studio_tests PRIVATE omartrix-studio_core Qt6::Test)
add_test(NAME omartrix-studio_tests COMMAND omartrix-studio_tests)
set_tests_properties(omartrix-studio_tests PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)

# `cmake --install build --prefix ~/.local` puts the app in the launcher
# before it is packaged; a package installs the same files under /usr.
include(GNUInstallDirs)
install(TARGETS omartrix-studio RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES share/omartrix-studio.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES share/omartrix-studio.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
install(FILES ${CMAKE_SOURCE_DIR}/../LICENSE DESTINATION ${CMAKE_INSTALL_DATADIR}/licenses/omartrix-studio)
