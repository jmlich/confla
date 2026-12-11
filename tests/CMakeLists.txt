find_package(Qt${QT_MAJOR} REQUIRED COMPONENTS Qml QuickTest)

# QML tests: Data.qml and the pages are loaded from the same resources as in the app.
add_executable(tst_qml qml/tst_qml.cpp ${CMAKE_SOURCE_DIR}/confla.qrc ${CMAKE_SOURCE_DIR}/platform-${FLAVOR}.qrc)
target_compile_definitions(tst_qml PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}/qml"
    TEST_DATA_DIR="${CMAKE_CURRENT_SOURCE_DIR}/data" FLAVOR="${FLAVOR}")
target_link_libraries(tst_qml PRIVATE Qt${QT_MAJOR}::Qml Qt${QT_MAJOR}::QuickTest)
# Text for the log, JUnit XML with one result per test function for CI
add_test(NAME tst_qml COMMAND tst_qml -o -,txt -o ${CMAKE_CURRENT_BINARY_DIR}/tst_qml-junit.xml,junitxml)
# The expected times are in UTC; the parser must not depend on the time zone of the phone.
set_tests_properties(tst_qml PROPERTIES ENVIRONMENT "TZ=America/New_York;LC_ALL=C.UTF-8;QT_QPA_PLATFORM=offscreen")

# Network cache: QML images are kept in the disk cache, XMLHttpRequest downloads are not.
find_package(Qt${QT_MAJOR} REQUIRED COMPONENTS Network Test)
add_executable(tst_networkcache cpp/tst_networkcache.cpp ${CMAKE_SOURCE_DIR}/src/customnetworkaccessmanager.cpp
    ${CMAKE_SOURCE_DIR}/src/networkaccessmanagerfactory.cpp)
target_include_directories(tst_networkcache PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_compile_definitions(tst_networkcache PRIVATE IMAGE_FILE="${CMAKE_SOURCE_DIR}/qml/images/noimage.png")
target_link_libraries(tst_networkcache PRIVATE Qt${QT_MAJOR}::Quick Qt${QT_MAJOR}::Network Qt${QT_MAJOR}::Test)
add_test(NAME tst_networkcache COMMAND tst_networkcache)
set_tests_properties(tst_networkcache PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

# UI screenshots: the app starts without a screen with the menu from tests/data, opens the pages from
# screenshots.steps and saves them to screenshots/NAME.png. A QML error on any page fails the test.
# With xvfb-run the app draws with OpenGL (Mesa llvmpipe); the offscreen platform skips shader effects.
set(TEST_DATA_DIR ${CMAKE_CURRENT_SOURCE_DIR}/data)
configure_file(data/menu.json.in ${CMAKE_CURRENT_BINARY_DIR}/menu.json @ONLY)
find_program(XVFB_RUN xvfb-run)
if(XVFB_RUN)
    set(SCREENSHOT_DISPLAY ${XVFB_RUN} -a -s "-screen 0 1440x900x24")
    set(SCREENSHOT_PLATFORM xcb)
else()
    set(SCREENSHOT_DISPLAY "")
    set(SCREENSHOT_PLATFORM offscreen)
endif()
# With the KDE desktop style and the Breeze color schemes, the pages look as on Plasma, in light and dark.
set(SCREENSHOT_THEMES light)
set(SCREENSHOT_STYLE "")
if(FLAVOR STREQUAL "kirigami" AND EXISTS "${QT6_INSTALL_PREFIX}/${QT6_INSTALL_QML}/org/kde/desktop/qmldir"
    AND EXISTS "/usr/share/color-schemes/BreezeDark.colors")
    set(SCREENSHOT_THEMES light dark)
    set(SCREENSHOT_STYLE "QT_QUICK_CONTROLS_STYLE=org.kde.desktop;")
endif()
foreach(THEME ${SCREENSHOT_THEMES})
    if(THEME STREQUAL "dark")
        set(SCREENSHOT_TEST ui_screenshots_dark)
        set(SCREENSHOT_DIR screenshots-dark)
        set(SCREENSHOT_SCHEME BreezeDark)
    else()
        set(SCREENSHOT_TEST ui_screenshots)
        set(SCREENSHOT_DIR screenshots)
        set(SCREENSHOT_SCHEME BreezeLight)
    endif()
    add_test(NAME ${SCREENSHOT_TEST} COMMAND ${SCREENSHOT_DISPLAY}
        ${CMAKE_CURRENT_SOURCE_DIR}/run-screenshots.sh $<TARGET_FILE:harbour-confla>)
    set_tests_properties(${SCREENSHOT_TEST} PROPERTIES
        TIMEOUT 180
        ENVIRONMENT "QT_QPA_PLATFORM=${SCREENSHOT_PLATFORM};QSG_RENDER_LOOP=basic;LC_ALL=en_US.UTF-8;TZ=Europe/Brussels;QML_XHR_ALLOW_FILE_READ=1;${SCREENSHOT_STYLE}CONFLA_COLOR_SCHEME=${SCREENSHOT_SCHEME};CONFLA_MENU_URL=file://${CMAKE_CURRENT_BINARY_DIR}/menu.json;CONFLA_SCREENSHOT_STEPS=${CMAKE_CURRENT_SOURCE_DIR}/screenshots.steps;CONFLA_SCREENSHOT_DIR=${CMAKE_CURRENT_BINARY_DIR}/${SCREENSHOT_DIR}"
        FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;Screenshot steps:")
endforeach()
