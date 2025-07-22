# Using BlueALSA Together with PipeWire or PulseAudio

> [!IMPORTANT]
> This document refers to BlueALSA components by the names used in
> release v5.0.0 or later. For release v4.3.1 or earlier please note that:
> * The `bluealsad` daemon was called `bluealsa`
> * The `bluealsactl` utility was called `bluealsa-cli`

PipeWire (https://pipewire.org) is now the most commonly used audio server on
modern Linux desktops, and is also very widely used in server installations too.
PulseAudio (https://www.freedesktop.org/wiki/Software/PulseAudio/) was the
de-facto Linux standard audio server, particularly for desktop installations,
before PipeWire was adopted, and is still used by many distributions. Many linux
distributions' desktops require either PipeWire or PulseAudio in order to
provide full functionality.

Both PipeWire and PulseAudio have their own Bluetooth audio implementation which
works well in most usage scenarios. If you _**need**_ to use PipeWire
or PulseAudio for any reason then it is recommended to use its internal
Bluetooth audio implementation; and only attempt this integration if you have
some very specific use-case that requires it. Conversely, if you do not need a
general purpose audio server and your system works well using only ALSA
applications, then it is recommended to use BlueALSA for Bluetooth audio and not
to run PipeWire or PulseAudio at all.

Of course, there may be rare occasions when you find it necessary to run
BlueALSA in combination with PipeWire or PulseAudio. This wiki article describes
one method of achieving this in an integrated way.

## Preparing PipeWire or PulseAudio for use with BlueALSA

BlueZ allows only one service to register as provider of a Bluetooth profile, so
it is necessary to disable the PipeWire or PulseAudio Bluetooth modules in order
to use BlueALSA.

### Disable PipeWire Bluetooth Support

If using PipeWire, the PipeWire Bluetooth SPA module can be disabled using
WirePlumber. WirePlumber changed its configuration file format and syntax in
release 0.5.0; so this method depends on the WirePlumber version in use.

* WirePlumber release 0.5.0 and later:

   Override the default configuration by creating the file (you may need to
   create the directory path):

   **/etc/wireplumber/wireplumber.conf.d/disable-bluetooth.conf**

   with the following contents:
   ```text
   wireplumber.profiles = {
       main = {
           hardware.bluetooth = disabled
           monitor.bluez = disabled
           monitor.bluez.seat-monitoring = disabled
       }
   }
   ```

* WirePlumber release 0.4.17 and earlier:

   For these releases it is sufficient to override the single lua file which by
   default enables Bluetooth support. So we only need to create an empty file:

   **/etc/wireplumber/bluetooth.lua.d/90-enable-all.lua**

With both methods it is necessary to re-start the `wireplumber` service to
apply the configuration change.

```console
systemctl --user restart wireplumber
```

To restore Bluetooth support in PipeWire, simply delete the file created above,
then restart WirePlumber.

### Disable PulseAudio Bluetooth modules

If using PulseAudio, there are three ways to disable the PulseAudio Bluetooth
modules.

1. Uninstall the module packages

   Many distributions deliver the PulseAudio Bluetooth modules as separate
   packages, and so for these the simplest solution is to uninstall those
   packages. For example, on Ubuntu

   ```console
   sudo apt remove pulseaudio-module-bluetooth
   ```

2. Remove the modules from the PulseAudio configuration

   If the modules cannot be uninstalled, then they can still be disabled in the
   PulseAudio configuration. This is achieved by editing the file

   **/etc/pulse/default.pa**

   to comment out the Bluetooth module entries as shown here:

   ```text
   ### Automatically load driver modules for Bluetooth hardware
   #.ifexists module-bluetooth-policy.so
   #load-module module-bluetooth-policy
   #.endif

   #.ifexists module-bluetooth-discover.so
   #load-module module-bluetooth-discover
   #.endif
   ```

   Restart the PulseAudio service to read the new configuration. On most desktop
   systems this service is configured to automatically restart, so it is
   sufficient to type:

   ```console
   pulseaudio --kill
   ```

3. Unload the PulseAudio Bluetooth modules at runtime

   It is possible to temporarily remove the modules at runtime with the
   commands:

   ```console
   pactl unload-module module-bluetooth-policy
   pactl unload-module module-bluetooth-discover
   ```

   Note that these commands will have to be re-run each time PulseAudio is
   restarted.

***

## Adding BlueALSA Devices as PipeWire or PulseAudio Sinks / Sources

With the above changes, it is possible to run the BlueALSA service at the same
time as PipeWire or PulseAudio. Applications will have to connect to ALSA
directly using the ALSA API to use Bluetooth devices; neither PipeWire nor
PulseAudio will see them. So applications that are configured to use the
PipeWire or PulseAudio APIs (including most desktop volume control panels) will
be unable to use Bluetooth audio.
That may be good enough for many systems, so this section is optional and only
relevant if you need to use BlueALSA devices via the PipeWire or PulseAudio API.

> [!Important]
> This approach should be considered as "experimental" and as such suffers many
> compromises and limitations. It is not suitable for production systems.
>
> In particular:
> * both PipeWire and PulseAudio rely on an accurate timer on the associated
> sound card to achieve stream synchronization, for example with a video
> stream or for loopback to another audio device. A BlueALSA PCM has no
> associated sound card, and the ALSA external IO plugin API does not support
> period time-stamping, so that stream synchronization is not possible when
> using BlueALSA with PulseAudio and difficult with PipeWire. This issue can
> also cause regular "glitches" in the audio stream if PipeWire or PulseAudio
> is trying to synchronise the stream.
>
> * there is no way to associate a BlueALSA PCM with its BlueALSA volume
> control in either PipeWire or PulseAudio. So volume controls in PipeWire and
> PulseAudio clients operate a software control created internally. It is not
> possible to operate the BlueALSA hardware volume control using such clients.

> [!Warning]
> **Unfortunately Pipewire commit [90075b8](https://github.com/PipeWire/pipewire/commit/90075b838c2e75601b63eb26d37be8de6027d207)
> (release 1.2.7, November 2024) modified the ALSA plugin module such that it
> is not possible to load an ALSA device that is not on a sound card. For
> distributions using that Pipewire release (e.g. Ubuntu 25.04) it is not
> possible to use a BlueALSA device in Pipewire.**
>
> **That issue was fixed by commit [7bc8430](https://github.com/PipeWire/pipewire/commit/7bc84305e6fba8327e2203b6c65c51c71fb9a396)
> which was applied to the master branch and also cherry-picked onto branch 1.2
> so that pipewire releases 1.2.8 and later (or releases earlier than 1.2.7)
> are OK.**

It is possible to manually add ALSA PCM devices to Pipewire using either
`pw-cli` or the PulseAudio tool `pactl` (if the `pipewire-pulse` service is
running). In the remainder of this article the `pactl` examples can be used
with either Pipewire or PulseAudio, the `pw-cli` examples only with Pipewire.

### Configure PulseAudio to suspend on idle

PipeWire and PulseAudio immediately open each BlueALSA PCM device that is
loaded. To prevent wastage of Bluetooth bandwidth and remote device battery
charge, and to avoid problems with some devices that support both A2DP and SCO
PCMs, the PCM must be "suspended" when not actively transferring audio.

PipeWire suspends a BlueALSA device immediately that its stream stops, so there
is no extra configuration required; but for PulseAudio it is necessary to
explicitly suspend the device. Most PulseAudio GUI tools (including
`pavucontrol`) do not allow the user to manually suspend and unsuspend sinks
and sources. The workaround for this is to enable the "suspend-on-idle"
feature, with a sufficiently low timeout. Some linux distributions enable this
feature, others do not. To check if your PulseAudio instance has this module
loaded, use:

```console
pactl list modules
```

and look for the module-suspend-on-idle entry:

```text
Module #20
	Name: module-suspend-on-idle
	Argument: timeout=5
	Usage counter: n/a
	Properties:
		module.author = "Lennart Poettering"
		module.description = "When a sink/source is idle for too long, suspend it"
		module.version = "11.1"
```

The Module number, and other parameter values, may differ.

If the module is loaded, check the "Argument:" parameter. We need a low timeout
value because there will be silence of that amount of time when switching from
A2DP to SCO. If the Argument is blank, the default timeout is 5 seconds.

If the module is not loaded or the timeout needs to be changed, we must edit the
file
**/etc/pulse/default.pa**.
Add an entry (or edit an existing entry) as:

```text
### Automatically suspend sinks/sources that become idle for too long
load-module module-suspend-on-idle timeout=2
```

> [!Important]
> `pavucontrol` by default shows volume meters for each device, and these
> prevent the devices from being suspended while `pavucontrol` is running.
> To disable the volume meters, and thus enable the auto suspend feature when
> `pavucontrol` is running, go to the pavucontrol **Configuration** tab and
> uncheck the "Show volume meters" checkbox in the bottom left-hand corner.

### Create sink and / or source objects

Each Bluetooth device that you wish to use with PipeWire or PulseAudio needs to
be added individually as a sink, source, or both as appropriate. If you wish to
use both A2DP and SCO profiles for a single device, then they too will need to
be added individually.

The way to add a device with `pactl` is to load the `module-alsa-sink` or
`module-alsa-source` modules with appropriate parameters. In order to later
remove a device, it is helpful to make a note of the module index allocated to
it. The utility `pactl` returns that index on successful completion. The
complete list of parameters for these modules can be seen here:
https://www.freedesktop.org/wiki/Software/PulseAudio/Documentation/User/Modules/

If using `pw-cli` then use the `create-node` command to create an **Adapter**
node. `pw-cli` commands accept the node name so the allocated node id is not
needed to be able to later remove the node.

Always give the device a unique internal name, so that we can use it to identify
the correct node when using PulseAudio or PipeWire command line tools such as
`pactl`, `pacmd` or `pw-cli`. We recommend a name starting with "bluealsa" and
including the device address and profile to make it easily identifiable. For
example `bluealsa.sink.XX_XX_XX_XX_XX_XX.a2dp`. With `pactl` use the parameter
`sink_name` (for playback) or `source_name` (for capture); with `pw-cli` use the
property `node.name`.

We recommend also setting the number of channels, sample rate and sample format.

It is helpful to also give the device a user-friendly description for use in the
description displayed in graphical tools such as `pavucontrol` or other desktop
sound control applications/widgets, by using the `sink_properties` or
`source_properties` parameter as appropriate with `pactl` or `node.description`
property with `pw-cli`.

It is also possible to set the display icon. With `pactl` this is done in the
source_properties parameter (see the example below); with `pw-cli` use the
`media.icon` property. The icon will default to "audio-card" but you may prefer
to use "audio-speakers-bluetooth", "audio-headphones-bluetooth",
"audio-headset-bluetooth", "phone-bluetooth", or maybe just "bluetooth".
The icons actually available will depend on your desktop distribution.

The device must first be connected before adding to PulseAudio or Pipewire.

For example, to load a playback (sink) device, set its internal name (sink_name
for sinks, source_name for sources) to "bluealsa.sink.XX_XX_XX_XX_XX_XX.a2dp",
set its user-friendly description to "Jabra Bluetooth Headphones", set its
channels, rate, format and icon, and record its allocated module index:

- Using `pactl`:
  ```bash
  MODULE=$(pactl load-module module-alsa-sink device='bluealsa:DEV=XX:XX:XX:XX:XX:XX,PROFILE=a2dp' channels=2 format='s16le' rate=48000 sink_name='bluealsa.sink.XX_XX_XX_XX_XX_XX.a2dp' sink_properties="device.description='Jabra\ Bluetooth\ Headphones'device.icon_name=bluetooth")
  ```
  (Note the need to escape space characters with a backslash in the description
  field. Do not leave any space between property settings.)

  The procedure for a capture (source) device is the same, except to use
  'source' in place of 'sink' in the commands:

  ```bash
  MODULE=$(pactl load-module module-alsa-source device='bluealsa:DEV=XX:XX:XX:XX:XX:XX,PROFILE=a2dp' channels=2 format='s16le' rate=44100 source_name=bluealsa.source.XX_XX_XX_XX_XX_XX.a2dp source_properties="device.description='My\ iPhone'device.icon_name=bluetooth")
  ```

- Using `pw-cli`:
  ```bash
  pw-cli create-node adapter '{ factory.name=api.alsa.pcm.sink api.alsa.path="bluealsa:DEV=XX:XX:XX:XX:XX:XX,PROFILE=a2dp" node.description="Jabra Bluetooth Headphones" node.name="bluealsa.sink.XX_XX_XX_XX_XX_XX.a2dp" audio.format=S16_LE audio.channels=2 audio.rate=48000 media.class=Audio/Sink object.linger=true }'
  ```
 Note that spaces in the description are not escaped.

To remove the device using `pactl`, type
```console
pactl unload-module $MODULE
```
or when using `pw-cli`:
```console
pw-cli destroy bluealsa.sink.XX_XX_XX_XX_XX_XX.a2dp
```

#### Special notes for BlueALSA Capture (PipeWire/PulseAudio source) devices

A common use-case with PipeWire or PulseAudio is to use sinks to play audio from
applications to speakers, but to use sources only to route incoming audio from a
device (e.g. a mobile phone) directly to the speakers using the PipeWire or
PulseAudio internal loopback module. However, this module needs to be able to
synchronize the Bluetooth stream with the output device, and as noted above this
does not work with BlueALSA PCMs. So for this specific case with BlueALSA, the
best results are usually obtained by using `bluealsa-aplay` and not to load the
BlueALSA PCM using module-alsa-source. Note that both PipeWire and PulseAudio
are normally run in the user's session, so bluealsa-aplay must also be run under
the user's account to have permission to connect to the audio service. See the
section [bluealsa-aplay](#bluealsa-aplay) below.

If it is required to direct the audio to recording applications, then it is
possible to use `module-alsa-source`. As there is no need to control the rate
at which samples are read from the device when recording to a file, this
normally works well.

For example, if you use `bluealsa.source.XX_XX_XX_XX_XX_XX.A2DP` as the
source_name when loading the BlueALSA PCM, then to record a stream from it use:

```console
pw-record --target bluealsa.source.XX_XX_XX_XX_XX_XX.A2DP filename.wav
```

or

```console
parecord --device bluealsa.source.XX_XX_XX_XX_XX_XX.A2DP filename.wav
```

### Delay / Latency reporting

Neither PipeWire nor PulseAudio use the PCM delay property of an ALSA PCM.

For PulseAudio there is no alternative method informing an application of the
delay, so video synchronization is impossible.

When using PipeWire, there is a node parameter called "ProcessLatency", which
works much the same way as the BlueALSA "ClientDelay" property, and we can
use "ProcessLatency" to "fix" the delay reported to the application. For
example, if `bluealsactl info` reports `Delay: 286.0 ms`, then (assuming we
set the sink_name to `bluealsa.sink.XX_XX_XX_XX_XX_XX.a2dp`) we can do:

```console
pw-cli set-param 'bluealsa.sink.XX_XX_XX_XX_XX_XX.a2dp' ProcessLatency '{ ns = 286000000 }'
```

## Automating The Addition Of BlueALSA Devices to PipeWire or PulseAudio

It is possible to automate the above procedure by running a service that listens
for D-Bus ObjectManager events from org.bluealsa and invokes the above `pw-cli`
or `pactl` commands in response to the addition and removal of BlueALSA PCMs.

These examples use the program `bluealsa-agent` from the
[bluealsa-autoconfig project](https://github.com/borine/bluealsa-autoconfig)
to deal with the BlueALSA D-Bus interface. Install either the Pipewire or
PulseAudio script as a `bluealsa-agent` command, and run the
`bluealsa-agent` service with the command line option `--status=Running,Delay`.

On Bluetooth source nodes (a2dp-source, hfp-ag, hsp-ag) the PulseAudio sinks and
sources are created as soon as the device connects; on target nodes (a2dp-sink,
hfp-hf, hsp-hs) the sinks and sources are created only when the audio stream is
started by the remote device.

### Pipewire example

```bash
#!/bin/bash

# Some variables which can be used to customise this script.

# Select which device types to exclude from loading into pipewire.
# A space separated list of types, where valid types are:
#    a2dp_source a2dp_sink sco_source sco_sink
# outputs (speakers, headphones) are "sinks",
# inputs (microphones) are "sources".
# By default no devices are excluded
# For example, to exclude all sources (recommended when using with
# bluealsa-aplay):
#   EXCLUDE="a2dp_source sco_source"
EXCLUDE="a2dp_source sco_source sco_sink"

# Change this if you wish to use a different icon for clients such as
# pavucontrol.
ICON_NAME="bluetooth"

# For BlueALSA playback devices only, set this to "yes" to use the most recently
# connected BlueALSA PCM as the PipeWire or PulseAudio default device.
SET_DEFAULT_SINK=yes

# Do not change anything below this line.

[[ "${EXCLUDE,,}" =~ "${BLUEALSA_PCM_PROPERTY_TRANSPORT_TYPE,,}_${BLUEALSA_PCM_PROPERTY_MODE,,}" ]] && exit

declare -A pw_format=(
	[U8]=U8
	[S16_LE]=S16_LE
	[S24_LE]=S24_LE
	[S32_LE]=S32_LE
)

set_latency() {
	local name="$1"
	if [[ -z "$name" ]] ; then
		local addr="$BLUEALSA_PCM_PROPERTY_ADDRESS"
		local type="$BLUEALSA_PCM_PROPERTY_TRANSPORT_TYPE"
		local mode="$BLUEALSA_PCM_PROPERTY_MODE"
		name="bluealsa.${mode}.${addr//:/_}.$type"
	fi
	local client_delay=$(( BLUEALSA_PCM_PROPERTY_CLIENT_DELAY * 100000))
	local delay=$(( BLUEALSA_PCM_PROPERTY_DELAY * 100000))
	local latency=$((client_delay + delay))
	(( latency > 0 )) || return
	pw-cli set-param "$name" ProcessLatency "{ ns = $latency }" &>/dev/null
}

unload_module() {

	local mode="$BLUEALSA_PCM_PROPERTY_MODE"
	local addr="$BLUEALSA_PCM_PROPERTY_ADDRESS"
	local type="$BLUEALSA_PCM_PROPERTY_TRANSPORT_TYPE"
	local name="bluealsa.${mode}.${addr//:/_}.$type"
	pw-cli destroy "$name" 2>/dev/null && wpctl clear-default
}

load_module() {

	local addr="$BLUEALSA_PCM_PROPERTY_ADDRESS"
	local type="$BLUEALSA_PCM_PROPERTY_TRANSPORT_TYPE"
	local profile="$BLUEALSA_PCM_PROPERTY_PROFILE"
	local device="bluealsa:DEV=$addr,PROFILE=$type"
	local mode="$BLUEALSA_PCM_PROPERTY_MODE"
	local alias="$BLUEALSA_PCM_PROPERTY_NAME"
	local name="bluealsa.${mode}.${addr//:/_}.$type"
	local description="Bluetooth: $alias ($profile)"
	local format="${pw_format[$BLUEALSA_PCM_PROPERTY_FORMAT]}"
	[[ -n "$format" ]] || return
	local channels="$BLUEALSA_PCM_PROPERTY_CHANNELS"
	local rate="$BLUEALSA_PCM_PROPERTY_RATE"

	pw-cli create-node adapter '{ factory.name=api.alsa.pcm.sink api.alsa.path="'$device'" node.description="'$description'" node.name="'$name'" audio.format="'$format'" audio.channels="'$channels'" audio.rate="'$rate'" media.class=Audio/Sink object.linger=true }'

	set_latency "$name"

	if [[ "$SET_DEFAULT_SINK" == yes && "$mode" == "sink" ]] ; then
		local key id
		read key id <<<$(pw-cli info "$name") 2>/dev/null
		[[ "$key" == "id:" && "$id" ]] && wpctl set-default "$id" 2>/dev/null
	fi
}

case "$BLUEALSA_PCM_PROPERTY_TRANSPORT" in
	*-source|*-AG)
		case "$1" in
			"add") load_module ;;
			"remove") unload_module ;;
			"update") set_latency ;;
		esac
		;;
	*)
		case "$1" in
			"update")
				[[ "$BLUEALSA_PCM_PROPERTY_CHANGES" == *RUNNING* ]] || exit
				if [[ "$BLUEALSA_PCM_PROPERTY_RUNNING" == "true" ]] ; then
					load_module
				else
					unload_module
				fi
				;;
			"remove")
				unload_module
				;;
		esac
		;;
esac
```

### PulseAudio example

```bash
#!/bin/bash

# Some variables which can be used to customise this script.

# Select which device types to exclude from loading into pipewire/pulseaudio.
# A space separated list of types, where valid types are:
#    a2dp_source a2dp_sink sco_source sco_sink
# outputs (speakers, headphones) are "sinks",
# inputs (microphones) are "sources".
# By default no devices are excluded
# For example, to exclude all sources (recommended when using with
# bluealsa-aplay):
#   EXCLUDE="a2dp_source sco_source"
EXCLUDE=

# Change this if you wish to use a different icon for clients such as
# pavucontrol.
ICON_NAME="bluetooth"

# For BlueALSA playback devices only, set this to "yes" to use the most recently
# connected BlueALSA PCM as the PipeWire or PulseAudio default device.
SET_DEFAULT_SINK=

# Directory in which to store state information for each connected device
DATADIR="/tmp/bluealsa-agent/$(basename $0)"

# Do not change anything below this line.

state_file="${2:1}"
state_file="${DATADIR}/${state_file//\//_}"

declare -A pa_format=(
	[U8]=u8
	[S16_LE]=s16le
	[S24_LE]=s24-32le
	[S32_LE]=s32le
)

unload_module() {
	read module_id default_id <"$state_file"
	if [[ "$module_id" ]] ; then
		pactl unload-module "$module_id" 2>/dev/null
		rm -f "$state_file"
		if [[ "$default_id" ]] ; then
			pactl set-default-sink "$default_id"
		fi
	fi
}

load_module() {
	[[ "${EXCLUDE,,}" =~ "${BLUEALSA_PCM_PROPERTY_TRANSPORT_TYPE,,}_${BLUEALSA_PCM_PROPERTY_MODE,,}" ]] && return

	[[ -f "$state_file" ]] && unload_module

	[[ -d "$DATADIR" ]] || mkdir -p "$DATADIR" || {
		echo "Cannot create state directory [$DATADIR]" >&2
		return 1
	}

	local addr="$BLUEALSA_PCM_PROPERTY_ADDRESS"
	local type="$BLUEALSA_PCM_PROPERTY_TRANSPORT_TYPE"
	local profile="$BLUEALSA_PCM_PROPERTY_PROFILE"
	local device="bluealsa:DEV=$addr,PROFILE=$type"
	local mode="$BLUEALSA_PCM_PROPERTY_MODE"
	local alias="$BLUEALSA_PCM_PROPERTY_NAME"
	local name="bluealsa.${mode}.${addr//:/_}.$type"
	local description="Bluetooth:\ ${alias// /\\ }\ ($profile)"
	local format="${pa_format[$BLUEALSA_PCM_PROPERTY_FORMAT]}"
	[[ -n "$format" ]] || return
	local channels="$BLUEALSA_PCM_PROPERTY_CHANNELS"
	local rate="$BLUEALSA_PCM_PROPERTY_RATE"

	local module_id=$(pactl load-module "module-alsa-$mode" "format='$format'" "rate='$rate'" "channels='$channels'" "device='$device'" "${mode}_name='$name'" "${mode}_properties=device.description='$description'device.icon_name='$ICON_NAME'")
	[[ "$module_id" ]] || return

	default_id=
	if [[ "$SET_DEFAULT_SINK" == yes && "$mode" == "sink" ]] ; then
		default_id="$(pactl get-default-sink)"
		pactl set-default-sink "$name"
	fi

	echo "$module_id $default_id" >"$state_file"
}

case "$BLUEALSA_PCM_PROPERTY_TRANSPORT" in
	*-source|*-AG)
		case "$1" in
			"add") load_module ;;
			"remove") unload_module ;;
		esac
		;;
	*)
		case "$1" in
			"update")
				[[ "$BLUEALSA_PCM_PROPERTY_CHANGES" == *RUNNING* ]] || exit
				if [[ "$BLUEALSA_PCM_PROPERTY_RUNNING" == "true" ]] ; then
					load_module
				else
					unload_module
				fi
				;;
			"remove")
				unload_module
				;;
		esac
		;;
esac
```

See the comments near the top of each script for more information on customising
various aspects of the script.

> [!Note]
> When switching a stream from an A2DP sink to a SCO sink on the same
> device, there may be several seconds of silence before the stream resumes,
> because with some Bluetooth devices SCO playback will only commence when the
> A2DP device is suspended by PulseAudio or vice-versa.

## bluealsa-aplay

It is possible to have the sound from `bluealsa-aplay` played through PipeWire
(or PulseAudio), and controlled using PipeWire or PulseAudio clients.
Note that both PipeWire and PulseAudio are normally run in the user's session,
so `bluealsa-aplay` must also be run under the user's account to have
permission to connect to the audio service.

To run `bluealsa-aplay` as a user service, create a service unit file called
`/etc/systemd/user/bluealsa-aplay.service` containing:

```ini
[Unit]
Description=BlueALSA player service
Documentation=man:bluealsa-aplay(1)
Requisite=dbus.service

[Service]
Type=simple
ExecStart=/usr/bin/bluealsa-aplay --pcm=pipewire --volume=software
Restart=on-failure

[Install]
WantedBy=default.target
```

To use the PulseAudio ALSA plugin, or to select a specific output device rather
than the default, modify the `bluealsa-aplay` command line. For example:
```ini
ExecStart=/usr/bin/bluealsa-aplay --pcm=pipewire:NODE=alsa_output.pci-0000_00_1b.0.analog-stereo --volume=software
```
```ini
ExecStart=/usr/bin/bluealsa-aplay --pcm=pulse:DEVICE=alsa_output.pci-0000_00_1b.0.analog-stereo --volume=software
```

If you wish to allow the remote device to control the pipewire volume then this
can be enabled on the `bluealsa-aplay` command line. For example:
```ini
ExecStart=/usr/bin/bluealsa-aplay --pcm=pipewire --volume=mixer --mixer-device=pipewire --mixer-control=Master
```
> [!Note]
> `bluealsa-aplay` version 4.3.1 and earlier was unable to operate a control
> that does not have dB scaling information. The `pipewire` and `pulse` ALSA ctl
> plugins do not provide this information. So for those versions `bluealsa-aplay`
> is unable to implement remote volume control via pipewire or pulseaudio.

If you wish to allow the remote device to control the volume in hardware then it
is necessary to by-pass the PipeWire/PulseAudio `Master` control and operate the
underlying ALSA device control directly. For this to work reliably it is
necessary to choose a specific output PCM using the `--pcm=` option above and
then set the `--mixer-device=` and `--mixer-control` options appropriately.
For example:

```ini
ExecStart=/usr/bin/bluealsa-aplay --pcm=pipewire:NODE=alsa_output.pci-0000_00_1b.0.analog-stereo --volume=mixer --mixer-device=hw:PCH --mixer-control=Master
```

or when using PulseAudio:

```ini
ExecStart=/usr/bin/bluealsa-aplay --pcm=pulse:DEVICE=alsa_output.pci_0000_00_1b.0.analog-stereo --volume=mixer --mixer-device=hw:PCH --mixer-control=Master
```
> [!Note]
> For BlueALSA release v4.3.1 and earlier use `--mixer-name=`,
> not `--mixer-control=`

To record a Bluetooth stream at the same time as playing it through speakers,
we can use the "monitor" ports of the output device. When using the Pipewire
API it is necessary to explicitly enable the monitor, so for example if
`bluealsa-aplay` is playing a stream to the output
`alsa_output.pci-0000_00_1b.0.analog-stereo` then we can record it as:
```console
pw-record -P '{stream.capture.sink=true }' --target alsa_output.pci-0000_00_1b.0.analog-stereo filename.wav 
```

When using the PulseAudio API, the output monitors are automatically enabled,
so we can use, for example:
```console
parecord --device alsa_output.pci-0000_00_1b.0.analog-stereo.monitor filename.wav
```

Alternatively, with Pipewire, we can record the `bluealsa-aplay` output
directly from the application:
```console
pw-record -P '{stream.capture.sink=true }' --target bluealsa-aplay filename.wav
```
