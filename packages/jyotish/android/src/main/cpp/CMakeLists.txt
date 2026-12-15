# CMakeLists.txt for Swiss Ephemeris Android build
cmake_minimum_required(VERSION 3.18.1)

project("swisseph")

# Get the directory containing this CMakeLists.txt
# Path: packages/jyotish/android/src/main/cpp/CMakeLists.txt
# Source: packages/jyotish/native/swisseph/swisseph-master/src/

# Build the path to the Swiss Ephemeris source directory.
#
# CMAKE_CURRENT_SOURCE_DIR is <package>/android/src/main/cpp, so four levels up
# is the package root. Resolve from there instead of from the repository root:
# the repository-root form only worked while this package sat at
# packages/jyotish in this monorepo, and broke as soon as the package was
# consumed from the pub cache or vendored anywhere else.
get_filename_component(JYOTISH_PACKAGE_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../../../.." ABSOLUTE)
set(SWISSEPH_SOURCE_DIR "${JYOTISH_PACKAGE_ROOT}/native/swisseph/swisseph-master/src")

message(STATUS "CMAKE_CURRENT_SOURCE_DIR: ${CMAKE_CURRENT_SOURCE_DIR}")
message(STATUS "JYOTISH_PACKAGE_ROOT: ${JYOTISH_PACKAGE_ROOT}")
message(STATUS "SWISSEPH_SOURCE_DIR: ${SWISSEPH_SOURCE_DIR}")

# Check if source files exist
if(NOT EXISTS "${SWISSEPH_SOURCE_DIR}/sweph.c")
    message(FATAL_ERROR "Swiss Ephemeris source files not found at ${SWISSEPH_SOURCE_DIR}. Please download from https://github.com/aloistr/swisseph")
endif()

# Collect all C source files for the Swiss Ephemeris library
set(SWISSEPH_SRC
    ${SWISSEPH_SOURCE_DIR}/swecl.c
    ${SWISSEPH_SOURCE_DIR}/swedate.c
    ${SWISSEPH_SOURCE_DIR}/swehel.c
    ${SWISSEPH_SOURCE_DIR}/swehouse.c
    ${SWISSEPH_SOURCE_DIR}/swejpl.c
    ${SWISSEPH_SOURCE_DIR}/swemmoon.c
    ${SWISSEPH_SOURCE_DIR}/swemplan.c
    ${SWISSEPH_SOURCE_DIR}/sweph.c
    ${SWISSEPH_SOURCE_DIR}/swephlib.c
)

# Create the shared library
add_library(swisseph SHARED ${SWISSEPH_SRC})

# Include directory for headers
target_include_directories(swisseph PRIVATE ${SWISSEPH_SOURCE_DIR})

# Link with required libraries
target_link_libraries(swisseph 
    android
    log
    m  # math library
)

# Keep the shared library compatible with Android devices that use 16 KB pages.
# --build-id=none: the default build-id hashes in the build path, which
# breaks F-Droid reproducible builds (docs/FDROID_REPRODUCIBLE_BUILD.md).
target_link_options(swisseph PRIVATE
    "-Wl,-z,max-page-size=16384"
    "-Wl,-z,common-page-size=16384"
    "-Wl,--build-id=none"
)

# Compiler flags for position-independent code. -ffile-prefix-map keeps any
# __FILE__ expansions relative to the package root instead of embedding the
# absolute checkout path (which differs between CI and F-Droid).
target_compile_options(swisseph PRIVATE -fPIC -O2 -Wdate-time
    "-ffile-prefix-map=${JYOTISH_PACKAGE_ROOT}=."
)

