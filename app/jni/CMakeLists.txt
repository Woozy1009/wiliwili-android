# wiliwili-android JNI build entry.
#
# Directory layout (relative to this file, app/jni/):
#   SDL/        SDL2 sources (junction to borealis library/lib/extern/SDL, see setup.ps1)
#   borealis/   junction to D:\DSH\src\borealis (setup.ps1)
#   wiliwili/   junction to D:\DSH\src\wiliwili (setup.ps1)
#   mpv-prebuilt/   prebuilt libmpv (include/mpv/*.h + lib/<abi>/libmpv.so)
#
# Build target: libwiliwili.so loaded by SDLActivity.

cmake_minimum_required(VERSION 3.22)
project(wiliwili_android)

get_filename_component(JNI_DIR "${CMAKE_CURRENT_LIST_FILE}" PATH)

if(NOT EXISTS "${JNI_DIR}/SDL/CMakeLists.txt")
    message(FATAL_ERROR "SDL sources not found at app/jni/SDL - run setup.ps1 first")
endif()
if(NOT EXISTS "${JNI_DIR}/borealis/CMakeLists.txt")
    message(FATAL_ERROR "borealis not found at app/jni/borealis - run setup.ps1 first")
endif()
if(NOT EXISTS "${JNI_DIR}/wiliwili/CMakeLists.txt")
    message(FATAL_ERROR "wiliwili not found at app/jni/wiliwili - run setup.ps1 first")
endif()

set(WILI_ROOT "${JNI_DIR}/wiliwili")

# ============================================================================
# SDL2 (built from source, static). Must come before borealis because
# borealis' PLATFORM_ANDROID branch links against the SDL2 targets.
# ============================================================================
set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON CACHE BOOL "" FORCE)
set(SDL_TEST OFF CACHE BOOL "" FORCE)
add_subdirectory("${JNI_DIR}/SDL" sdl_build EXCLUDE_FROM_ALL)

# ============================================================================
# borealis UI library (static). Its library/CMakeLists.txt handles
# PLATFORM_ANDROID: compiles platforms/{sdl,desktop,android}, links SDL2,
# fmt, tweeny, yogacore, tinyxml2, nanovg, glad.
# ============================================================================
set(PLATFORM_ANDROID ON CACHE BOOL "" FORCE)
set(USE_LIBROMFS OFF CACHE BOOL "" FORCE)          # resources unpacked at runtime instead
set(BRLS_USE_OPENCC OFF CACHE BOOL "" FORCE)       # no s2t conversion for slim build
set(BRLS_UNITY_BUILD OFF CACHE BOOL "" FORCE)      # defined in commonOption.cmake normally
set(BOREALIS_PATH "${JNI_DIR}/borealis/library" CACHE PATH "" FORCE)
add_subdirectory("${JNI_DIR}/borealis/library" borealis_build)

# ============================================================================
# wiliwili third-party deps (from wiliwili/library/CMakeLists.txt)
# ============================================================================
set(WILI_LIBRARY_DIR "${WILI_ROOT}/library")

# --- cpr + curl + mbedtls (all local sources, no FetchContent) ---
# Use mbedTLS 3.6 LTS: curl 8.10's mbedtls.c relies on 3-segment version
# numbers (>=3.0/>=3.2/>=3.6) and 3.x APIs; mbedTLS 2.28 (2-segment version)
# makes curl take broken code paths -> mbedtls_ssl_setup BAD_CONFIG (-0x5E80).
set(MBEDTLS_DIR "${JNI_DIR}/../../src/mbedtls36" CACHE PATH "" FORCE)
set(ENABLE_TESTING OFF CACHE BOOL "" FORCE)
set(ENABLE_PROGRAMS OFF CACHE BOOL "" FORCE)
set(USE_STATIC_MBEDTLS_LIBRARY ON CACHE BOOL "" FORCE)
set(USE_SHARED_MBEDTLS_LIBRARY OFF CACHE BOOL "" FORCE)
set(MBEDTLS_FATAL_WARNINGS OFF CACHE BOOL "" FORCE)
add_subdirectory("${MBEDTLS_DIR}" mbedtls_build EXCLUDE_FROM_ALL)
set(MBEDTLS_INCLUDE_DIRS "${MBEDTLS_DIR}/include" CACHE STRING "" FORCE)
set(MBEDTLS_LIBRARY mbedcrypto CACHE STRING "" FORCE)
set(MBEDX509_LIBRARY mbedx509 CACHE STRING "" FORCE)
set(MBEDCRYPTO_LIBRARY mbedcrypto CACHE STRING "" FORCE)

# Point cpr at local curl sources instead of FetchContent download
set(CURL_DIR "${JNI_DIR}/../../src/curl" CACHE PATH "" FORCE)

# --- CA certificates for Android ---
# curl's "auto" CA detection is skipped when cross-compiling
# (CMAKE_CROSSCOMPILING=ON), which would leave mbedTLS with no CA store and
# break all HTTPS (and thus WBI signing). Point curl explicitly at the
# Android system CA directory. mbedTLS' x509_crt_parse_path() iterates every
# file in the directory, so the plaintext *.pem system certs work fine.
set(CURL_CA_PATH "/system/etc/security/cacerts" CACHE STRING "" FORCE)
set(CURL_CA_BUNDLE "none" CACHE STRING "" FORCE)

set(CPR_USE_SYSTEM_CURL OFF)
set(CPR_ENABLE_SSL ON)
set(CPR_FORCE_MBEDTLS_BACKEND ON)
set(CPR_SKIP_CA_BUNDLE_SEARCH ON)
set(CPR_BUILD_TESTS OFF)
set(BUILD_SHARED_LIBS OFF)
set(ZLIB_DISABLED_BY_PARENT ON)   # skip zlib FetchContent download
set(CURL_ZLIB OFF)
set(CURL_ENABLE_EXPORT_TARGET OFF CACHE BOOL "" FORCE)  # mbedtls 2.28 has no export set
set(CURL_USE_LIBSSH2 OFF CACHE BOOL "" FORCE)
set(CPR_SKIP_INSTALL ON CACHE BOOL "" FORCE)            # subproject build, no install needed
add_subdirectory("${WILI_LIBRARY_DIR}/cpr" cpr_build EXCLUDE_FROM_ALL)

# --- QR-Code-generator ---
add_library(qrcode STATIC "${WILI_LIBRARY_DIR}/QR-Code-generator/cpp/qrcodegen.cpp")
target_include_directories(qrcode PUBLIC "${WILI_LIBRARY_DIR}/QR-Code-generator/cpp")
set_property(TARGET qrcode PROPERTY CXX_STANDARD 17)

# --- pystring ---
add_library(pystring STATIC "${WILI_LIBRARY_DIR}/pystring/pystring.cpp")
target_include_directories(pystring PUBLIC "${WILI_LIBRARY_DIR}/pystring")
set_property(TARGET pystring PROPERTY CXX_STANDARD 17)

# --- lunasvg (SVG rendering) ---
set(BUILD_SHARED_LIBS OFF)
set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)
add_subdirectory("${WILI_LIBRARY_DIR}/lunasvg" lunasvg_build EXCLUDE_FROM_ALL)

# --- mongoose (embedded webserver for DLNA, single-file lib, no CMake) ---
add_library(mongoose STATIC "${WILI_LIBRARY_DIR}/mongoose/mongoose.c")
target_include_directories(mongoose PUBLIC "${WILI_LIBRARY_DIR}/mongoose")
target_compile_definitions(mongoose PRIVATE MG_ENABLE_IPV6=1 MG_ENABLE_LINES=1)

# --- libpdr (DLNA) ---
file(GLOB_RECURSE PDR_SRC "${WILI_LIBRARY_DIR}/libpdr/src/*.cpp")
add_library(pdr ${PDR_SRC})
set_property(TARGET pdr PROPERTY CXX_STANDARD 17)
target_include_directories(pdr PUBLIC "${WILI_LIBRARY_DIR}/libpdr/include")
target_link_libraries(pdr mongoose tinyxml2)

# ============================================================================
# wiliwili app
# ============================================================================
file(GLOB_RECURSE WILI_SRC "${WILI_ROOT}/wiliwili/source/*.cpp")

add_library(wiliwili SHARED ${WILI_SRC})

target_include_directories(wiliwili PRIVATE
    "${WILI_ROOT}/wiliwili/include"
    "${WILI_ROOT}/wiliwili/include/api"
)

target_compile_definitions(wiliwili PRIVATE
    BUILD_PACKAGE_NAME="cn.xfangfang.wiliwili.android"
    BUILD_VERSION_MAJOR=1
    BUILD_VERSION_MINOR=6
    BUILD_VERSION_REVISION=0
    BUILD_TAG_VERSION="v1.6.0-android"
    BUILD_TAG_SHORT="android"
)

target_compile_options(wiliwili PRIVATE -ffunction-sections -fdata-sections)

# ============================================================================
# mpv (prebuilt). UI-only fallback if missing.
# ============================================================================
set(MPV_PREBUILT "${JNI_DIR}/mpv-prebuilt")
if(EXISTS "${MPV_PREBUILT}/include/mpv/client.h")
    message(STATUS "Linking prebuilt mpv: ${MPV_PREBUILT}")
    target_include_directories(wiliwili PRIVATE "${MPV_PREBUILT}/include")
    target_link_libraries(wiliwili PRIVATE "${MPV_PREBUILT}/lib/${ANDROID_ABI}/libmpv.so")
else()
    message(WARNING "mpv-prebuilt not found - UI-only build, playback will not work")
endif()

target_link_libraries(wiliwili PRIVATE
    borealis
    cpr::cpr
    qrcode
    pystring
    lunasvg
    pdr
    SDL2::SDL2-static
    android log
)

# SDL headers for wiliwili sources
target_include_directories(wiliwili PRIVATE "${JNI_DIR}/SDL/include")