# Welcome to the bluez-alsa project wiki!

> [!WARNING]
> BlueALSA release 5.0.0 uses new names for some core components:
>
> * The `bluealsa` daemon is now called `bluealsad`
> * The `bluealsa-cli` utility is now called `bluealsactl`
>
> This wiki has been updated for use with release 5.0.0 and later.
> See the wiki guide [Migrating from release 4.3.1 or earlier](./Migrating-from-release-4.3.1-or-earlier)
> for more information.

## Building and Installing BlueALSA

* [Patents and copyright relating to Bluetooth codecs](./Patents-and-copyright-relating-to-Bluetooth-codecs)
* [Installation from source](./Installation-from-source)
* [Migrating from release 4.3.1 or earlier](./Migrating-from-release-4.3.1-or-earlier)

## System Integration

* [Bluetooth pairing and connecting](./Bluetooth-Pairing-And-Connecting)
* [Systemd integration](./Systemd-integration)
* [JACK integration](./Using-BlueALSA-with-the-JACK-Audio-Connection-Kit)
* [PipeWire or PulseAudio integration](./PulseAudio-integration) ( *experimental* )

## Manual Pages

The manual pages not are part of the wiki, they are included in the project
sources. However, for convenience we include links to the latest versions here.

* [bluealsad](https://github.com/arkq/bluez-alsa/blob/master/doc/bluealsad.8.rst)
* [BlueALSA ALSA plugins](https://github.com/arkq/bluez-alsa/blob/master/doc/bluealsa-plugins.7.rst)
* [bluealsa-aplay](https://github.com/arkq/bluez-alsa/blob/master/doc/bluealsa-aplay.1.rst)
* [bluealsactl](https://github.com/arkq/bluez-alsa/blob/master/doc/bluealsactl.1.rst)
* [bluealsa-rfcomm](https://github.com/arkq/bluez-alsa/blob/master/doc/bluealsa-rfcomm.1.rst)
* [a2dpconf](https://github.com/arkq/bluez-alsa/blob/master/doc/a2dpconf.1.rst)
* [hcitop](https://github.com/arkq/bluez-alsa/blob/master/doc/hcitop.1.rst)

To see the manual page for an earlier release, click the link to the latest
release above, then click on the branch selector button near the top of the
page, click on the "Tags" tab and select the required release tag.

The D-Bus API documentation is also in manual page format:

* [org.bluealsa.Manager1](https://github.com/arkq/bluez-alsa/blob/master/doc/org.bluealsa.Manager1.7.rst)
* [org.bluealsa.PCM1](https://github.com/arkq/bluez-alsa/blob/master/doc/org.bluealsa.PCM1.7.rst)
* [org.bluealsa.RFCOMM1](https://github.com/arkq/bluez-alsa/blob/master/doc/org.bluealsa.RFCOMM1.7.rst)

## BlueALSA ALSA Plugins

* [Using BlueALSA with other ALSA plugins](./Using-BlueALSA-with-other-ALSA-plugins)
* [Using BlueALSA as default ALSA PCM](./Using-BlueALSA-as-default-ALSA-PCM)
* [Using BlueALSA with HFP and HSP devices](./Using-BlueALSA-with-HFP-and-HSP-Devices)

## bluealsa-aplay

* [Using ALSA devices with bluealsa-aplay](./ALSA-devices-with-bluealsa‐aplay)

## BLE MIDI

* [Using BlueALSA as BLE‐MIDI server](./Using-BlueALSA-as-BLE-MIDI-server)

## D-Bus API

* [Using the BlueALSA D-Bus API](./Using-the-BlueALSA-D%E2%80%90Bus-API)

## Specific Use Case Descriptions

Articles contributed by users describing their own use of BlueALSA. Some of
these articles may be outdated as the original authors might not always
continue to maintain them.

* [Setting up a USB audio device as a Bluetooth speaker under Ubuntu](./Setting-up-a-USB-audio-device-as-a-Bluetooth-speaker-under-Ubuntu)
* [Using BlueALSA with dmix](./Using-BlueALSA-with-dmix)
* [Using bluealsa-aplay with dsnoop](./Using-bluealsa‐aplay-with-dsnoop)

## Archived Pages

These pages apply to older releases of BlueALSA

* [Using the BlueALSA ALSA pcm plugin](./|-ARCHIVE:-Using-the-BlueALSA-ALSA-pcm-plugin) (for release 3.1.0 and earlier)
* [Systemd integration (outdated version)](./|-ARCHIVE:-Systemd-integration-(outdated-and-deprecated))
