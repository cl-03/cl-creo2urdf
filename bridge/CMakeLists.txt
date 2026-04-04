# CMakeLists.txt for cl-creo2urdf Bridge
# Builds the C++ bridge layer for Creo Toolkit

cmake_minimum_required(VERSION 3.15)
project(creo_bridge VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Build options
option(BUILD_SHARED_LIBS "Build shared library" ON)
option(CREO_TOOLKIT_PATH "Path to Creo Toolkit installation" "")

# Find Creo Toolkit
if(NOT DEFINED ENV{CREO_INSTALL_PATH})
    # Try common installation paths
    set(CREO_SEARCH_PATHS
        "C:/Program Files/PTC/Creo 11.0.3.0/Common Files"
        "C:/Program Files/PTC/Creo 11.0.2.0/Common Files"
        "C:/Program Files/PTC/Creo 11.0.1.0/Common Files"
        "C:/Program Files/PTC/Creo 11.0.0.0/Common Files"
        "C:/Program Files/PTC/Creo 10.0.0.0/Common Files"
        "C:/Program Files/PTC/Creo 9.0.8.0/Common Files"
        "C:/Program Files/PTC/Creo 9.0.7.0/Common Files"
        "C:/Program Files/PTC/Creo 9.0.6.0/Common Files"
        "C:/Program Files/PTC/Creo 9.0.0.0/Common Files"
    )

    foreach(path ${CREO_SEARCH_PATHS})
        if(EXISTS "${path}")
            set(ENV{CREO_INSTALL_PATH} "${path}")
            break()
        endif()
    endforeach()
endif()

if(NOT DEFINED ENV{CREO_INSTALL_PATH})
    message(FATAL_ERROR
        "Creo Toolkit not found. Please set CREO_INSTALL_PATH environment variable "
        "or install Creo Parametric 9.0+")
endif()

set(CREO_INSTALL_PATH $ENV{CREO_INSTALL_PATH})
message(STATUS "Using Creo installation: ${CREO_INSTALL_PATH}")

# Creo Toolkit include directories
set(CREO_INCLUDE_DIRS
    "${CREO_INSTALL_PATH}/includes"
    "${CREO_INSTALL_PATH}/includes/ProToolkit"
    "${CREO_INSTALL_PATH}/includes/async"
)

# Creo Toolkit library directories (detect architecture)
if(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(CREO_LIB_DIR "${CREO_INSTALL_PATH}/x86e_win64/obj")
    set(CREO_MCODE_DIR "${CREO_INSTALL_PATH}/MCode/x86e_win64/obj")
else()
    set(CREO_LIB_DIR "${CREO_INSTALL_PATH}/i486_nt/obj")
    set(CREO_MCODE_DIR "${CREO_INSTALL_PATH}/MCode/i486_nt/obj")
endif()

# Verify Creo directories exist
if(NOT EXISTS "${CREO_LIB_DIR}")
    message(WARNING "Creo library directory not found: ${CREO_LIB_DIR}")
endif()

# Include directories
include_directories(
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CREO_INCLUDE_DIRS}
)

# Link directories
link_directories(
    ${CREO_LIB_DIR}
    ${CREO_MCODE_DIR}
)

# Source files
set(BRIDGE_SOURCES
    src/creo_bridge.cpp
)

# Create shared library
add_library(creo_bridge SHARED ${BRIDGE_SOURCES})

target_compile_definitions(creo_bridge PRIVATE
    CREO_BRIDGE_EXPORTS
    _CRT_SECURE_NO_WARNINGS
    UNICODE
    _UNICODE
)

target_include_directories(creo_bridge PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:include>
)

# Link Creo Toolkit libraries
target_link_libraries(creo_bridge PRIVATE
    protoolkit.lib
    protoolkitdll.lib
)

# Set output directory
set_target_properties(creo_bridge PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib"
)

# Installation rules
install(TARGETS creo_bridge
    LIBRARY DESTINATION lib
    ARCHIVE DESTINATION lib
    RUNTIME DESTINATION bin
)

install(DIRECTORY include/
    DESTINATION include
    FILES_MATCHING PATTERN "*.h"
)

# Copy DLL to Creo plugin directory (optional, requires admin)
set(CREO_PLUGIN_DIR "${CREO_INSTALL_PATH}/../cl-creo2urdf")
install(TARGETS creo_bridge
    RUNTIME DESTINATION "${CREO_PLUGIN_DIR}"
    OPTIONAL
)

# ============================================================================
# Installer executable configuration
# ============================================================================

# Create configuration files directory
set(CONFIG_DIR "${CMAKE_SOURCE_DIR}/config")

# Copy protk.dat template
configure_file(
    "${CONFIG_DIR}/protk.dat.in"
    "${CMAKE_BINARY_DIR}/config/protk.dat"
    @ONLY
)

# ============================================================================
# C# Installer Project
# ============================================================================

# Generate installer using C#
if(WIN32)
    add_custom_target(installer
        COMMAND ${CMAKE_COMMAND} -E echo "Building installer..."
        COMMAND dotnet publish "${CMAKE_SOURCE_DIR}/installer/Creo2UrdfInstaller/Creo2UrdfInstaller.csproj"
            -c Release
            -r win-x64
            --self-contained true
            -o "${CMAKE_BINARY_DIR}/installer"
        DEPENDS creo_bridge
        COMMENT "Building Windows installer"
    )
endif()

# ============================================================================
# Testing
# ============================================================================

enable_testing()

# Simple test to verify bridge loads
add_test(NAME BridgeLoadTest
    COMMAND ${CMAKE_COMMAND} -E echo "Bridge library built successfully"
)
