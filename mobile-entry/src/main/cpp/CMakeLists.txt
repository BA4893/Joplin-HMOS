project(rnapp)
cmake_minimum_required(VERSION 3.4.1)
set(CMAKE_SKIP_BUILD_RPATH TRUE)
set(OH_MODULE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../oh_modules")
set(RNOH_APP_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
set(RNOH_CPP_DIR "${OH_MODULE_DIR}/@rnoh/react-native-openharmony/src/main/cpp")
set(RN_OHOS_NODE_MODULES_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../../mobile-rn/node_modules/@react-native-ohos")
set(CMAKE_ASM_FLAGS "-Wno-error=unused-command-line-argument -Qunused-arguments")
set(CMAKE_CXX_FLAGS "-fstack-protector-strong -Wl,-z,relro,-z,now,-z,noexecstack -s -fPIE -pie")
include_directories(BEFORE "${CMAKE_CURRENT_SOURCE_DIR}/compat")
add_compile_definitions(WITH_HITRACE_SYSTRACE)
set(WITH_HITRACE_SYSTRACE 1)

add_subdirectory("${RNOH_CPP_DIR}" ./rn)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/clipboard/harmony/clipboard/src/main/cpp" ./rnoh_clipboard)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/netinfo/harmony/netinfo/src/main/cpp" ./rnoh_netinfo)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-device-info/harmony/device_info/src/main/cpp" ./rnoh_device_info)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-document-picker/harmony/document_picker/src/main/cpp" ./rnoh_document_picker)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-file-viewer/harmony/file_viewer/src/main/cpp" ./rnoh_file_viewer)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-image-picker/harmony/image_picker/src/main/cpp" ./rnoh_image_picker)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-inappbrowser-reborn/harmony/inappbrowser/src/main/cpp" ./rnoh_inappbrowser_reborn)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-localize/harmony/rn_localize/src/main/cpp" ./rnoh_localize)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-permissions/harmony/permissions/src/main/cpp" ./rnoh_permissions)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-safe-area-context/harmony/safe_area/src/main/cpp" ./rnoh_safe_area)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-share/harmony/react_native_share/src/main/cpp" ./rnoh_share)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-sqlite-storage/platforms/harmony/sqlite_storage/src/main/cpp" ./rnoh_sqlite_storage)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-svg/harmony/svg/src/main/cpp" ./rnoh_svg)
add_subdirectory("${RN_OHOS_NODE_MODULES_DIR}/react-native-webview/harmony/rn_webview/src/main/cpp" ./rnoh_webview)

add_library(rnoh_app SHARED
    "./PackageProvider.cpp"
    "./JoplinHarmonyTurboModule.cpp"
    "${RNOH_CPP_DIR}/RNOHAppNapiBridge.cpp"
)

target_link_libraries(rnoh_app PUBLIC
    rnoh
    rnoh_clipboard
    rnoh_netinfo
    device_info
    rnoh_document_picker
    rnoh_file_viewer
    rnoh_image_picker
    rnoh_inappbrowser_reborn
    rnoh_localize
    rnoh_permissions
    rnoh_safe_area
    rnoh_share
    rnoh_sqlite_storage
    rnoh_svg
    rnoh_webview
)
