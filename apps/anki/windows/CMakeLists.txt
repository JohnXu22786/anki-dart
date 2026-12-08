# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(anki_app LANGUAGES CXX)

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "anki_app")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd"4100")
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Build and bundle the pinned Core bridge beside the Windows runner. Windows
# resolves a bare DLL name from the executable directory, matching the Dart
# FFI loader.
find_program(CARGO_EXECUTABLE cargo)
find_program(PROTOC_EXECUTABLE protoc)
if(NOT CARGO_EXECUTABLE OR NOT PROTOC_EXECUTABLE)
  message(FATAL_ERROR "Windows Core builds require Cargo and protoc on PATH.")
endif()
set(ANKI_CORE_BRIDGE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../rust/anki_core_bridge")
if(DEFINED ENV{CARGO_TARGET_DIR})
  set(ANKI_CORE_BRIDGE_TARGET_DIR "$ENV{CARGO_TARGET_DIR}")
else()
  set(ANKI_CORE_BRIDGE_TARGET_DIR "${CMAKE_BINARY_DIR}/anki_core_bridge")
endif()
set(ANKI_CORE_BRIDGE_LIBRARY
  "${ANKI_CORE_BRIDGE_TARGET_DIR}/release/anki_core_bridge.dll")
file(GLOB ANKI_CORE_BRIDGE_SOURCES CONFIGURE_DEPENDS
  "${ANKI_CORE_BRIDGE_DIR}/src/*.rs")
add_custom_command(
  OUTPUT "${ANKI_CORE_BRIDGE_LIBRARY}"
  COMMAND ${CMAKE_COMMAND} -E env
    "CARGO_TARGET_DIR=${ANKI_CORE_BRIDGE_TARGET_DIR}"
    "PROTOC=${PROTOC_EXECUTABLE}"
    ${CARGO_EXECUTABLE} build --locked --release
      --manifest-path "${ANKI_CORE_BRIDGE_DIR}/Cargo.toml"
  DEPENDS
    "${ANKI_CORE_BRIDGE_DIR}/Cargo.toml"
    "${ANKI_CORE_BRIDGE_DIR}/Cargo.lock"
    "${ANKI_CORE_BRIDGE_DIR}/anki_descriptors.bin"
    ${ANKI_CORE_BRIDGE_SOURCES}
  WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/.."
  VERBATIM
)
add_custom_target(anki_core_bridge DEPENDS "${ANKI_CORE_BRIDGE_LIBRARY}")

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")
add_dependencies(${BINARY_NAME} anki_core_bridge)


# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)

# flutter_local_notifications_windows still reaches the deprecated MSVC
# experimental coroutine header through Windows SDK headers. Silence only its
# STL1011 deprecation error so current Visual Studio toolchains can compile it.
if(TARGET flutter_local_notifications_windows)
  target_compile_definitions(flutter_local_notifications_windows PRIVATE
    _SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS
  )
endif()

# webview_all_windows 1.5.5 reaches the deprecated MSVC experimental coroutine
# header through Windows SDK headers. Keep the compatibility define scoped to
# that plugin, whose sources don't use the deprecated coroutine APIs.
if(TARGET webview_all_windows_plugin)
  target_compile_definitions(webview_all_windows_plugin PRIVATE
    _SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS
  )
endif()


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)
endif()

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

install(FILES "${ANKI_CORE_BRIDGE_LIBRARY}"
  DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# Copy the native assets provided by the build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)
