cmake_minimum_required(VERSION 3.16)

project(harbour-confla LANGUAGES CXX)

set(CMAKE_INCLUDE_CURRENT_DIR ON)

set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

# Kirigami uses Qt 6, the other flavors stay on Qt 5
if(FLAVOR STREQUAL "kirigami")
    set(QT_MAJOR 6)
    set(CMAKE_CXX_STANDARD 17)
else()
    set(QT_MAJOR 5)
    set(CMAKE_CXX_STANDARD 11)
endif()
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_VERBOSE_MAKEFILE ON)
set(CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

include(GNUInstallDirs)
include(FeatureSummary)

find_package(Qt${QT_MAJOR} COMPONENTS Core Gui Quick Sql DBus LinguistTools REQUIRED)
find_package(Git QUIET)

# a package build passes -DGIT_VERSION
if(NOT GIT_VERSION AND GIT_FOUND)
  execute_process(COMMAND
    "${GIT_EXECUTABLE}" describe --dirty --broken --always --tags
    WORKING_DIRECTORY "${CMAKE_SOURCE_DIR}"
    OUTPUT_VARIABLE GIT_VERSION
    ERROR_QUIET OUTPUT_STRIP_TRAILING_WHITESPACE
  )
endif()
if(NOT GIT_VERSION)
  set(GIT_VERSION "unknown")
endif()

add_definitions( -DGIT_VERSION="${GIT_VERSION}" )

if(NOT DEFINED FLAVOR)
    message(FATAL_ERROR "Please specify the platform using -DFLAVOR=platform as a CMake option. Supported platforms: kirigami, silica, qtcontrols, uuitk.")
elseif(FLAVOR STREQUAL "silica")
    add_definitions(-DMER_EDITION_SAILFISH)
    include(FindPkgConfig)
    pkg_search_module(SAILFISH sailfishapp REQUIRED)
elseif(FLAVOR STREQUAL "kirigami")
    add_definitions(-Dflavor_kirigami)
elseif(FLAVOR STREQUAL "qtcontrols")
    add_definitions(-Dflavor_qtcontrols)
elseif(FLAVOR STREQUAL "uuitk")
    add_definitions(-DUUITK_EDITION)
    # Clickable installs with prefix / and DESTDIR, where GNUInstallDirs would use usr/bin and usr/share;
    # the click desktop file expects bin/ and share/ in the click root
    set(CMAKE_INSTALL_BINDIR bin)
    set(CMAKE_INSTALL_DATAROOTDIR share)
    add_subdirectory(click)
else()
    message(FATAL_ERROR "Unsupported platform '${FLAVOR}'. Supported platforms: kirigami, silica, qtcontrols, uuitk.")
endif()

file(GLOB TS_FILES translations/*.ts)

if(FLAVOR STREQUAL "uuitk")
    add_definitions(-DTRANSLATION_FOLDER="./share/harbour-confla/translations")
else()
    add_definitions(-DTRANSLATION_FOLDER="${CMAKE_INSTALL_FULL_DATAROOTDIR}/harbour-confla/translations")
endif()

list(APPEND RESOURCES confla.qrc)
if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/platform-${FLAVOR}.qrc")
    list(APPEND RESOURCES "platform-${FLAVOR}.qrc")
else()
    message(WARNING "Resource file 'platform-${FLAVOR}.qrc' not found. Proceeding without it.")
endif()

set(SOURCES
    ./src/main.cpp
    ./src/customnetworkaccessmanager.cpp
    ./src/downloader.cpp
    ./src/filereader.cpp
    ./src/networkaccessmanagerfactory.cpp
    ./src/screenshotsteps.cpp
)

set(HEADERS
    ./src/customnetworkaccessmanager.h
    ./src/downloader.h
    ./src/filereader.h
    ./src/networkaccessmanagerfactory.h
    ./src/screenshotsteps.h
)

add_executable(harbour-confla
  ${SOURCES}
  ${HEADERS}
  ${RESOURCES}
  ${TS_FILES}
)
find_package(Qt${QT_MAJOR} COMPONENTS Gui Quick Positioning REQUIRED)

set(QM_FILES)
foreach(TS_FILE ${TS_FILES})
    get_filename_component(QM_NAME ${TS_FILE} NAME_WE)
    set(QM_FILE "${CMAKE_CURRENT_BINARY_DIR}/${QM_NAME}.qm")
    add_custom_command(OUTPUT ${QM_FILE}
        COMMAND Qt${QT_MAJOR}::lrelease -idbased ${TS_FILE} -qm ${QM_FILE}
        DEPENDS ${TS_FILE})
    list(APPEND QM_FILES ${QM_FILE})
endforeach()
add_custom_target(ui_translations DEPENDS ${QM_FILES})
add_dependencies(harbour-confla ui_translations)

install(FILES ${QM_FILES}
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/harbour-confla/translations")

install(TARGETS harbour-confla RUNTIME
        DESTINATION ${CMAKE_INSTALL_BINDIR})

target_include_directories(harbour-confla PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/..
)

target_compile_definitions(harbour-confla
  PRIVATE $<$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>:QT_QML_DEBUG>)

target_link_libraries(harbour-confla
  PRIVATE 
  Qt${QT_MAJOR}::Core Qt${QT_MAJOR}::Quick Qt${QT_MAJOR}::Positioning
  ${SAILFISH_LDFLAGS}
)

# Harbour does not allow libQt5Widgets
if(NOT FLAVOR STREQUAL "silica")
    find_package(Qt${QT_MAJOR} COMPONENTS Widgets REQUIRED)
    target_link_libraries(harbour-confla PRIVATE Qt${QT_MAJOR}::Widgets)
endif()

if(FLAVOR STREQUAL "silica")
    target_include_directories(harbour-confla PRIVATE
        $<BUILD_INTERFACE:
        ${SAILFISH_INCLUDE_DIRS}
        >)
endif()

install(FILES "harbour-confla.desktop"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/applications")


install(FILES "icons/108x108/harbour-confla.png"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/icons/hicolor/108x108/apps")

install(FILES "icons/172x172/harbour-confla.png"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/icons/hicolor/172x172/apps")

install(FILES "icons/128x128/harbour-confla.png"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/icons/hicolor/128x128/apps")

install(FILES "icons/86x86/harbour-confla.png"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/icons/hicolor/86x86/apps")

install(FILES "icons/scalable/harbour-confla.svg"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/icons/hicolor/scalable/apps")

if(FLAVOR STREQUAL "kirigami")
    install(FILES "io.github.jmlich.confla.metainfo.xml"
        DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/metainfo")
endif()

# Off by default, so that the packages do not need the Qt Test modules.
option(BUILD_TESTING "Build the tests" OFF)
if(BUILD_TESTING)
    enable_testing()
    add_subdirectory(tests)
endif()

file(WRITE "${CMAKE_BINARY_DIR}/QtCreatorDeployment.txt"
    "${CMAKE_INSTALL_PREFIX}\n${CMAKE_BINARY_DIR}/harbour-confla:bin\n")
