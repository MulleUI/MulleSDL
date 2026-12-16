## 0.3.0










* document `+usesSoftwareGLES2` and ``-os_presentRGBABytes:size:`` for presenting CPU-rendered RGBA frames through the software rendering path
* add instructions for consuming MulleSDL as a CMake `FetchContent` subproject, including all transitive dependencies
* drop the outdated `clib` install instructions



* replace the manual CMake FetchContent instructions with `mulle-sde add` and `clib install`
* update mulle-sde links to the new documentation site



* add BRAIN.md manifest and TOC.md index for the MulleSDL howto corpus
* point coder/debugger/verifier howto references at `asset/dox/api/toc/index.md`


feature: add software GLES2 rendering backend for SDL windows

* add optional software GLES2 backend (via mulle-aex-gl), enabled with `MULLE_SDL_USE_SOFTGLES2,` for windows without a GL context
* add +usesSoftwareGLES2 to query backend availability
* add `-os_presentRGBABytes:size:` to present CPU-rendered RGBA frames to the window surface
* add `-os_cancelClose` to cancel a pending window close
* fix inverted mouse scroll wheel direction so wheel movement matches natural/unnatural scrolling expectations


## 0.2.0








* fallback include/lib/Frameworks paths are now only added for pieces the primary configuration does not provide, so a build no longer picks up duplicated headers or libraries belonging to the host or another architecture
* ``mulle_append_unique_existing_path`` now appends only directories that actually exist
* added valgrind suppressions for the NVIDIA, Mesa and OSMesa GL drivers so the test suite runs clean under valgrind



feature: support consuming MulleSDL via `add_subdirectory` and `find_package`

* MulleSDL can now be embedded with `add_subdirectory():` dependencies resolve to CMake targets and propagate through the library interface, so a plain `target_link_libraries(` app PRIVATE MulleSDL) is enough
* installed `find_package(MulleSDL)` config now forwards dependencies via `find_dependency` and links the imported targets, avoiding undefined symbols for consumers
* initialization libraries are force-linked into consumers through a wrapper target, preserving whole-archive semantics for both `add_subdirectory` and installed consumption
* Windows executables embed a UTF-8 activeCodePage manifest, so argv and the environment arrive as UTF-8 instead of mojibake
* header staging now waits for dependency headers to be in place, fixing stage-2 compiles of an external `add_subdirectory` consumer without an SDK
* renamed InstallCMakeInclude to AddSubdirectorySupport and InstallCMakePackage to FindPackageSupport; the old names still forward
* fixed the `DEPENDENCY_IGNORE_SYSTEM_LIBARIES` misspelling to `DEPENDENCY_IGNORE_SYSTEM_LIBRARIES,` **BREAKING** for anyone who set the old name


## 0.1.0




feature: add effective window style mask API to SDLOSWindow

* new `+ effectiveWindowStyleMask:graphicsHints:` class method on SDLOSWindow
* added README usage docs and guides for the SDL backend
