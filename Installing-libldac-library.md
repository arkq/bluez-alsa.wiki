This page describes steps required for compilation and installation of the [LDAC](https://en.wikipedia.org/wiki/LDAC_(codec)) encoding library available in the Android project. Unfortunately, this library is dedicated for the Android codebase, so a little bit of hacking is required.

### Manual installation from source

Clone [`libldac`](https://android.googlesource.com/platform/external/libldac) git repository from the [Android project](https://android.googlesource.com/):

```sh
git clone https://android.googlesource.com/platform/external/libldac
cd libldac
```

#### a) Using autotools (recommended method):

Patch source tree with [autotools](https://en.wikipedia.org/wiki/GNU_Build_System) files:

```sh
wget \
  https://github.com/Arkq/arkq-overlay/raw/master/media-libs/libldac/files/Makefile.am \
  https://github.com/Arkq/arkq-overlay/raw/master/media-libs/libldac/files/configure.ac \
  https://github.com/Arkq/arkq-overlay/raw/master/media-libs/libldac/files/libldacBT.pc.in\
  https://github.com/Arkq/arkq-overlay/raw/master/media-libs/libldac/files/libldacBT_abr.pc.in
```

Compile and install:

```sh
autoreconf --install
./configure
make && make install
```

#### b) Using gcc only (simplified method):

```sh
gcc -shared -fPIC -Wl,-soname,libldacBT.so.1 -o libldacBT.so.1.0.0 -Iinc src/ldaclib.c src/ldacBT.c
ln -fs libldacBT.so.1.0.0 libldacBT.so.1
ln -fs libldacBT.so.1.0.0 libldacBT.so
ln -s $(pwd)/inc/ldacBT.h /usr/include/
ln -s $(pwd)/libldacBT.so* /usr/lib/
```

### Gentoo linux

Add local overlay by creating `/etc/portage/repos.conf/arkq-overlay.conf` with the content as follows:
```ini
[arkq]
location = /usr/local/portage/arkq-overlay
sync-type = git
sync-uri = https://github.com/Arkq/arkq-overlay.git
```

Then emerge `libldac` package.