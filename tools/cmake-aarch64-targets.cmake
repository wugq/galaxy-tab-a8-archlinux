# Fix imported targets after find_package() has run and before CMake generates
# compiler commands. A bare /usr/include bypasses the compiler's sysroot.
function(_gta8_fix_cross_targets)
  if(TARGET KF6::WindowSystem)
    get_target_property(_includes KF6::WindowSystem INTERFACE_INCLUDE_DIRECTORIES)
    list(REMOVE_ITEM _includes "/usr/include")
    set_property(TARGET KF6::WindowSystem PROPERTY INTERFACE_INCLUDE_DIRECTORIES "${_includes}")
  endif()
endfunction()

cmake_language(DEFER CALL _gta8_fix_cross_targets)
