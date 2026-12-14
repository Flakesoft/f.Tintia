cmake_minimum_required(VERSION 3.20)

project(f_tintia_installer LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_executable(f_tintia_installer WIN32
    main.cpp
    installer.rc
)

target_compile_definitions(f_tintia_installer PRIVATE
    UNICODE
    _UNICODE
)

set(INSTALLER_PAYLOAD "${CMAKE_CURRENT_SOURCE_DIR}/payload.zip")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${INSTALLER_PAYLOAD}")

if(EXISTS "${INSTALLER_PAYLOAD}")
    target_compile_definitions(f_tintia_installer PRIVATE
        INSTALLER_HAS_PAYLOAD
    )
    message(STATUS "Embedding installer payload: ${INSTALLER_PAYLOAD}")
else()
    message(WARNING
        "payload.zip not found; building installer without embedded payload")
endif()

target_link_libraries(f_tintia_installer PRIVATE
    shell32
    ole32
    advapi32
    windowscodecs
)

set_target_properties(f_tintia_installer PROPERTIES
    OUTPUT_NAME "f.Tintia Setup"
    LINK_FLAGS "/MANIFESTUAC:level='requireAdministrator'"
)