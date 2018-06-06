This page describes steps required for compilation and installation of the [LDAC](https://en.wikipedia.org/wiki/LDAC_(codec)) encoding library available in the Android project. Unfortunately, this library is dedicated for the Android codebase, so a little bit of hacking is required.

### Manual installation from source

Clone [`libldac`](https://android.googlesource.com/platform/external/libldac) git repository from the [Android project](https://android.googlesource.com/):

```sh
git clone https://android.googlesource.com/platform/external/libldac
cd libldac
```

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

### Gentoo linux

Add local overlay by creating `/etc/portage/repos.conf/arkq-overlay.conf` with the content as follows:
```ini
[arkq-overlay]
location = /usr/local/portage/arkq-overlay
sync-type = git
sync-uri = https://github.com/Arkq/arkq-overlay.git
```

Then emerge `libldac` package.