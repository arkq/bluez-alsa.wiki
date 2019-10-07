This page shows step by step the installation process of `bluez-alsa` from the source code for various Linux distributions. Note that, if possible, it is highly recommended to install `bluez-alsa` from a dedicated distribution repository. Also, this installation manual does not cover `bluealsa` daemon automatic startup, because it is out of the scope of the `bluez-alsa` repository. E.g. for systemd integration please look at the [systemd integration](https://github.com/Arkq/bluez-alsa/wiki/Systemd-integration) wiki page.

### 1. Debian/Ubuntu

Firstly make sure that all essential requirements are installed by running:

    sudo apt-get install automake build-essential libtool pkg-config
    sudo apt-get install libasound2-dev libbluetooth-dev libdbus-1-dev libglib2.0-dev libsbc-dev

Then (it is very important to do this step after essential requirements installation), in the `bluez-alsa` directory run the automatic reconfiguration as follows:

    autoreconf --install

Finally, create build directory, configure project, compile and install:

    mkdir build && cd build
    ../configure --enable-debug
    make && sudo make install

In order to compile additional codecs and utils, one must install additional dependencies:

    sudo apt-get install libfdk-aac-dev libmp3lame-dev libmpg123-dev libreadline-dev ofono
    ../configure --enable-aac --enable-mp3lame --enable-mpg123 --enable-ofono --enable-rfcomm
    make && sudo make install