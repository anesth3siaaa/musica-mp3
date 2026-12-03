cmake_minimum_required(VERSION 3.21)

project(Musica VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick Multimedia Sql Concurrent Svg)
qt_standard_project_setup(REQUIRES 6.5)
qt_policy(SET QTP0004 NEW)

find_package(PkgConfig REQUIRED)
pkg_check_modules(FFMPEG REQUIRED IMPORTED_TARGET
    libavformat libavcodec libavutil libswresample)

qt_add_executable(musica
    app/main.cpp
    app/Hotkeys.h          app/Hotkeys.cpp
    audio/Decoder.h        audio/Decoder.cpp
    audio/AudioEngine.h    audio/AudioEngine.cpp
    audio/Player.h         audio/Player.cpp
    library/Database.h     library/Database.cpp
    library/TagReader.h    library/TagReader.cpp
    library/AlbumModel.h   library/AlbumModel.cpp
    library/Library.h      library/Library.cpp
    library/Playlists.h    library/Playlists.cpp
)

set_source_files_properties(ui/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(musica
    URI Musica
    VERSION 1.0
    QML_FILES
        ui/Main.qml
        ui/Theme.qml
        ui/TitleBar.qml
        ui/TabSwitch.qml
        ui/IconButton.qml
        ui/AlbumGrid.qml
        ui/PlayerBar.qml
        ui/CoverArt.qml
        ui/AlbumList.qml
        ui/FolderIcon.qml
        ui/Dropdown.qml
        ui/OptionsPage.qml
        ui/OptionsFiles.qml
        ui/AlbumPage.qml
        ui/TrackMenu.qml
        ui/TrackButtons.qml
        ui/QueuePanel.qml
        ui/MetadataPopup.qml
        ui/OptionsCredits.qml
        ui/OptionsAudio.qml
        ui/OptionsHotkeys.qml
        ui/PlaylistCover.qml
        ui/PlaylistGrid.qml
        ui/PlaylistPage.qml
        ui/NamePopup.qml
        ui/ConfirmPopup.qml
        ui/MenuEntry.qml
        ui/PlaylistMenu.qml
        ui/PlaylistList.qml
        ui/OptionRow.qml
        ui/OptionSlider.qml
        ui/OptionCheckBox.qml
    RESOURCES
        ui/assets/icons/close.svg
        ui/assets/icons/keyboard_arrow_up.svg
        ui/assets/icons/keyboard_arrow_down.svg
        ui/assets/icons/pause.svg
        ui/assets/icons/play_arrow_filled.svg
        ui/assets/icons/skip_next_filled.svg
        ui/assets/icons/skip_previous_filled.svg
        ui/assets/icons/menu.svg
        ui/assets/icons/settings.svg
        ui/assets/icons/view_grid.svg
        ui/assets/icons/list.svg
        ui/assets/icons/chevron_backward.svg
        ui/assets/icons/dropdown_arrow.svg
        ui/assets/icons/menu_open.svg
        ui/assets/icons/playlist_play.svg
        ui/assets/icons/playlist_add.svg
        ui/assets/icons/info.svg
        ui/assets/icons/check_small.svg
        ui/assets/icons/add.svg
        ui/assets/icons/library_add.svg
        ui/assets/icons/volume_up.svg
        ui/assets/icons/volume_down.svg
        ui/assets/icons/volume_mute.svg
        ui/assets/icons/volume_off.svg
        ui/assets/fonts/NeutralSans_Regular.ttf
        ui/assets/fonts/NeutralSans_Meidum.ttf
        ui/assets/fonts/NeutralSans_Bold.ttf
        ui/assets/fonts/NeutralSans_Black.ttf
        ui/assets/images/github.png
        ui/assets/images/musica.svg
)

target_include_directories(musica PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

target_link_libraries(musica PRIVATE
    Qt6::Quick
    Qt6::Multimedia
    Qt6::Sql
    Qt6::Concurrent
    Qt6::Svg
    PkgConfig::FFMPEG
)

set_target_properties(musica PROPERTIES
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE TRUE
)

# App icon. The source is ui/assets/images/musica.svg (also the window icon at
# runtime); platform/ holds the per-OS formats generated from it.
if(WIN32)
    target_sources(musica PRIVATE platform/windows/musica.rc)
elseif(APPLE)
    set(MUSICA_ICNS ${CMAKE_CURRENT_SOURCE_DIR}/platform/macos/musica.icns)
    set_source_files_properties(${MUSICA_ICNS} PROPERTIES MACOSX_PACKAGE_LOCATION Resources)
    target_sources(musica PRIVATE ${MUSICA_ICNS})
    set_target_properties(musica PROPERTIES MACOSX_BUNDLE_ICON_FILE musica.icns)
endif()

# API docs: `cmake --build build --target docs` writes build/docs/html/.
# Settings live in docs/Doxyfile (CI runs it directly to publish to GitHub
# Pages); this only points the output at the build dir. Optional: the target
# exists only when Doxygen is installed, and it is not part of the default build.
find_package(Doxygen OPTIONAL_COMPONENTS dot)
if(DOXYGEN_FOUND)
    set(MUSICA_DOXYFILE ${CMAKE_CURRENT_BINARY_DIR}/Doxyfile)
    if(DOXYGEN_DOT_FOUND)
        set(MUSICA_HAVE_DOT YES)
    else()
        set(MUSICA_HAVE_DOT NO)
    endif()
    file(WRITE ${MUSICA_DOXYFILE}
        "@INCLUDE = ${CMAKE_CURRENT_SOURCE_DIR}/docs/Doxyfile\n"
        "PROJECT_NUMBER = ${PROJECT_VERSION}\n"
        "OUTPUT_DIRECTORY = ${CMAKE_CURRENT_BINARY_DIR}/docs\n"
        "HAVE_DOT = ${MUSICA_HAVE_DOT}\n")
    add_custom_target(docs
        COMMAND Doxygen::doxygen ${MUSICA_DOXYFILE}
        WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
        COMMENT "Generating API docs with Doxygen"
        VERBATIM)
endif()

# Install: `cmake --install build --prefix ~/.local` puts the binary, the
# launcher entry and the icon where Linux desktops look for them, so Wayland
# shows the Musica icon instead of a generic one.
include(GNUInstallDirs)
install(TARGETS musica
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    BUNDLE DESTINATION .)
if(UNIX AND NOT APPLE)
    install(FILES platform/linux/musica.desktop
        DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
    install(FILES ui/assets/images/musica.svg
        DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
endif()
