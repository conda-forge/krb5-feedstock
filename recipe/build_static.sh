#!/bin/bash
# Get an updated config.sub and config.guess
cp $BUILD_PREFIX/share/libtool/build-aux/config.* ./src/config
set -xe

export CPPFLAGS="${CPPFLAGS/-DNDEBUG/}"

# https://github.com/conda-forge/bison-feedstock/issues/7
export M4="${BUILD_PREFIX}/bin/m4"

if [[ "$target_platform" == osx-* ]]; then
    # the static libkrb5 uses the macOS CCAPI client (cc_initialize) from the
    # Kerberos framework; needed to link the in-tree programs (e.g. rpc unit tests)
    export LDFLAGS="${LDFLAGS} -framework Kerberos"
fi
if [[ "$target_platform" == "osx-arm64" ]]; then
    sed -i.bak "s@mig -header@mig -cc $(which $CC) -arch arm64 -header@g" src/lib/krb5/ccache/Makefile.in
fi
if [[ "$target_platform" != "$build_platform" ]]; then
    # This can't be deduced when cross-compiling
    export krb5_cv_attr_constructor_destructor=yes,yes
    export ac_cv_func_regcomp=yes
    export ac_cv_printf_positional=yes
fi

pushd src
  # krb5-static only ships the static libraries; don't build/link the programs
  # (statically linking them fails, e.g. duplicate symbols in kdb5_util on macOS)
  sed -i.bak 's@^\tkdc kadmin kprop clients appl tests \\$@\t\\@' Makefile.in
  grep -q "kdc kadmin kprop" Makefile.in && exit 1
  autoreconf -i
  ./configure --prefix=${PREFIX}          \
              --host=${HOST}              \
              --build=${BUILD}            \
              --without-tcl               \
              --without-readline          \
              --with-libedit              \
              --with-crypto-impl=openssl  \
              --without-system-verto      \
              --disable-shared            \
              --with-keyutils=${PREFIX}   \
              --enable-static

  make -j${CPU_COUNT} ${VERBOSE_AT}
  make install
popd
