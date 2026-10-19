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
