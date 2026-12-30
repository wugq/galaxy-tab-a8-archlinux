# CMake toolchain file for the packages, with the libraries of make-sysroot.sh.
# build-packages.sh builds in /mnt. The compiler flags come from makepkg-aarch64.conf
# through the environment.
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_SYSROOT /mnt/build/sysroot)
set(CMAKE_C_COMPILER aarch64-linux-gnu-gcc)
set(CMAKE_CXX_COMPILER aarch64-linux-gnu-g++)

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
set(ENV{PKG_CONFIG_SYSROOT_DIR} ${CMAKE_SYSROOT})
set(ENV{PKG_CONFIG_LIBDIR} ${CMAKE_SYSROOT}/usr/lib/pkgconfig:${CMAKE_SYSROOT}/usr/share/pkgconfig)

# Programs that run during the build, such as moc, come from the host
set(QT_HOST_PATH /usr)
set(KF6_HOST_TOOLING /usr/lib/cmake)

# The libc of the cross compiler has no sysroot, so look in ours first
set(_libs ${CMAKE_SYSROOT}/usr/lib)
foreach(_type EXE SHARED MODULE)
  set(CMAKE_${_type}_LINKER_FLAGS_INIT "-L${_libs} -B${_libs} -Wl,-rpath-link,${_libs}")
endforeach()

list(APPEND CMAKE_PROJECT_TOP_LEVEL_INCLUDES "${CMAKE_CURRENT_LIST_DIR}/cmake-aarch64-targets.cmake")
list(REMOVE_DUPLICATES CMAKE_PROJECT_TOP_LEVEL_INCLUDES)
