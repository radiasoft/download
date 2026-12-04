#!/bin/bash

openmc_dagmc() {
    declare p="$PWD"
    codes_download svalinn/DAGMC develop
    CC=mpicc CXX=mpicxx codes_cmake2 \
        -D BUILD_STATIC_LIBS=OFF \
        -D BUILD_TALLY=ON \
        -D DOUBLE_DOWN=ON \
        -D DOUBLE_DOWN_DIR="${codes_dir[prefix]}" \
        -D MOAB_DIR="${codes_dir[prefix]}"
    codes_cmake_build install
    cd "$p"
}

openmc_double_down() {
    declare p="$PWD"
    codes_download pshriwise/double-down v1.1.0
    # Leave avx2, but don't use native, since that might be avx512
    perl -pi -e 's{-march=native}{}' CMakeLists.txt
    codes_cmake2 -D MOAB_DIR="${codes_dir[prefix]}"
    codes_cmake_build install
    cd "$p"
}

openmc_main() {
    codes_yum_dependencies eigen3-devel
    codes_dependencies embree
    openmc_moab
    openmc_double_down
    openmc_dagmc
    openmc_openmc
}

openmc_moab() {
    declare p="$PWD"
    codes_download https://bitbucket.org/fathomteam/moab.git
    CC=mpicc CXX=mpicxx codes_cmake2 \
        -D BUILD_SHARED_LIBS=ON \
        -D ENABLE_HDF5=ON \
        -D ENABLE_MPI=ON \
        -D MPI_HOME="$(dirname $(dirname $(type -p mpicxx)))"
    codes_cmake_build install
    cd "$p"
}


openmc_openmc() {
    # master is stale (frozen since the 0.15.3 release); real development,
    # including v0.16.0 and later, happens on develop
    codes_download openmc-dev/openmc v0.16.0
    CC=mpicc CXX=mpicxx codes_cmake2 \
        -D HDF5_PREFER_PARALLEL=on \
        -D OPENMC_USE_DAGMC=on \
        -D OPENMC_USE_MPI=on
    codes_cmake_build install
}

openmc_python_install() {
    cd openmc
    codes_python_install
    # ENABLE_PYMOAB=ON (openmc_moab) is deprecated; install pymoab via pip
    # from the moab source (which uses scikit-build-core) instead
    cd ../moab
    codes_python_install
    # allow the last three to float
    declare -a x=(
        'neutronics_material_maker[density]==1.2.1'
        'pymeshlab==2025.7'
        'vtk==9.5.2'
        # Allow these versions to float, because we are using develop branch
        'dagmc_geometry_slice_plotter'
        'openmc-data-downloader'
        'git+https://github.com/svalinn/pydagmc.git'
        # sirepo still needs the old "tea" package (TEA branch); beamsim
        # needs the new "cortex-tea" package (tea-packaging branch). The
        # package names differ so both can be installed simultaneously.
        'git+https://github.com/aprilnovak/cortex.git@TEA#subdirectory=tea'
        'git+https://github.com/aprilnovak/cortex.git@tea-packaging#subdirectory=tea'
        # sirepo cortex isotopic pathway analysis; the metrics branch
        # isn't merged into main
        'git+https://github.com/pshriwise/openmc-pathway-analysis.git@metrics'
    )
    install_pip_install "${x[@]}"
}
