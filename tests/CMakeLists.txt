find_package(Qt${QT_MAJOR} REQUIRED COMPONENTS Qml QuickTest)

# QML tests: Data.qml and the pages are loaded from the same resources as in the app.
add_executable(tst_qml qml/tst_qml.cpp ${CMAKE_SOURCE_DIR}/confla.qrc ${CMAKE_SOURCE_DIR}/platform-${FLAVOR}.qrc)
target_compile_definitions(tst_qml PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}/qml"
    TEST_DATA_DIR="${CMAKE_CURRENT_SOURCE_DIR}/data" FLAVOR="${FLAVOR}")
target_link_libraries(tst_qml PRIVATE Qt${QT_MAJOR}::Qml Qt${QT_MAJOR}::QuickTest)
add_test(NAME tst_qml COMMAND tst_qml)
# The expected times are in UTC; the parser must not depend on the time zone of the phone.
set_tests_properties(tst_qml PROPERTIES ENVIRONMENT "TZ=America/New_York;LC_ALL=C.UTF-8;QT_QPA_PLATFORM=offscreen")

