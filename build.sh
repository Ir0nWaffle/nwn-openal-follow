#!/bin/sh
# Builds the patched 64-bit OpenAL32.dll with Docker.
#   1. copies the pinned OpenAL Soft source (openal-soft submodule, tag 1.25.2)
#   2. applies patches/*.patch
#   3. cross-compiles with mingw-w64 (static C/C++ runtime, WASAPI required)
# Output: dist/OpenAL32.dll (stripped) and its SHA-256.
set -e
cd "$(dirname "$0")"

if [ ! -f openal-soft/CMakeLists.txt ]; then
    git submodule update --init openal-soft
fi

rm -rf work dist
mkdir -p work/src dist
cp -a openal-soft/. work/src/
rm -rf work/src/.git

docker build -q -t nwn-oal-build -f Dockerfile.build . >/dev/null
docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/work" nwn-oal-build sh -c '
  set -e
  for p in patches/*.patch; do
    echo "Applying $p"
    patch -d work/src -p1 --forward --quiet < "$p"
  done
  cmake -S work/src -B work/build -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE=/work/work/src/XCompile.txt -DHOST=x86_64-w64-mingw32 \
    -DCMAKE_C_COMPILER=x86_64-w64-mingw32-gcc-posix \
    -DCMAKE_CXX_COMPILER=x86_64-w64-mingw32-g++-posix \
    -DCMAKE_BUILD_TYPE=Release \
    -DALSOFT_UTILS=OFF -DALSOFT_EXAMPLES=OFF -DALSOFT_TESTS=OFF \
    -DALSOFT_REQUIRE_WASAPI=ON \
    -DALSOFT_STATIC_LIBGCC=ON -DALSOFT_STATIC_STDCXX=ON -DALSOFT_STATIC_WINPTHREAD=ON \
    > work/cmake.log
  cmake --build work/build -j"$(nproc)"
  x86_64-w64-mingw32-strip -o dist/OpenAL32.dll work/build/OpenAL32.dll
'
sha256sum dist/OpenAL32.dll | tee dist/OpenAL32.dll.sha256
