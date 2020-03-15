# Using Bluealsa and PulseAudio Together

PulseAudio (https://www.freedesktop.org/wiki/Software/PulseAudio/) is the de-facto Linux standard audio server, particularly for desktop installations. Many linux distributions' desktops require PulseAudio in order to provide full functionality.

PulseAudio has its own bluetooth audio implementation which is sufficient in many common usage scenarios. However, it does not support the range of bluetooth codecs and other features that are offered by Bluealsa. Therefore it is sometimes desirable to have installed both Bluealsa (for all bluetooth audio capabilities) and PulseAudio (for desktop integration, audio stream routing, etc, etc).
 
Using these two services in the chain of audio processing results in a high latency. Not so high that it is an issue for music player applications, but high enough that video applications will find it difficult to synchronize sound to video. Therefore this is not a universal solution, but may be useful in some circumstances.

Unfortunately, Bluez allows only one service to register as provider of a bluetooth profile. Therefore, it is necessary to disable the PulseAudio bluetooth modules in order to use Pulseaudio in combination with Bluealsa.

## Preparing PulseAudio for use with Bluealsa

There are three ways to disable the PulseAudio bluetooth modules.

1. Uninstall the module packages

Many distributions deliver the PulseAudio bluetooth modules as separate packages, and so for these the simplest solution is to uninstall those packages. For example, on Ubuntu
```
sudo apt purge pulseaudio-module-bluetooth
```

2. Remove the modules from the PulseAudio configuration

If the modules cannot be uninstalled, then they can still be disabled in the PulseAudio global configuration. This is achieved by editing the file **/etc/pulse/default.pa** to comment out the bluetooth module entries as shown here:
```
### Automatically load driver modules for Bluetooth hardware
#.ifexists module-bluetooth-policy.so
#load-module module-bluetooth-policy
#.endif

#.ifexists module-bluetooth-discover.so
#load-module module-bluetooth-discover
#.endif
```
Restart the PulseAudio service to read the new configuration. On most desktop systems this service is configured to automatically restart, so it is sufficient to type:
```
pulseaudio --kill
```

3. Unload the PulseAudio bluetooth modules at runtime

It is possible to temporarily remove the modules at runtime with the commands:
```
pactl unload-module module-bluetooth-policy
pactl unload-module module-bluetooth-discover
```

## Adding Bluealsa Devices as PulseAudio Sinks / Sources

### 1. Define alsa pcm for bluealsa with no conversions

It is recommended to allow PulseAudio to perform any necessary audio format conversions internally, and not to use the alsa-lib "plug" or other alsa plugins. This is especially important if you have libasound version 1.1.2 or 1.1.3 which will otherwise cause the PulseAudio daemon to deadlock. A simple way to achieve this is to create a file **21-bluealsa-raw.conf** in the appropriate alsa config directory

- **/usr/share/alsa/alsa.conf.d/21-bluealsa-raw.conf** ( alsa-lib version <= 1.1.6 )
- **/etc/alsa/conf.d/21-bluealsa-raw.conf** ( alsa-lib version >= 1.1.7 )

Put the following into that file:
```
pcm.bluealsa_raw {
	@args [ SRV DEV PROFILE DELAY ]
	@args.SRV {
		type string
		default {
			@func refer
			name defaults.bluealsa.service
		}
	}
	@args.DEV {
		type string
		default {
			@func refer
			name defaults.bluealsa.device
		}
	}
	@args.PROFILE {
		type string
		default {
			@func refer
			name defaults.bluealsa.profile
		}
	}
	@args.DELAY {
		type integer
		default {
			@func refer
			name defaults.bluealsa.delay
		}
	}
	type bluealsa
	service $SRV
	device $DEV
	profile $PROFILE
	delay $DELAY
}
```
### 2. Create sink and / or source objects

Each bluetooth device that you wish to use with PulseAudio needs to be added individually as a sink, source, or both as appropriate. If you wish to use both A2DP and SCO profiles for a single device, then they too will need to be added individually.

The way to add a device is to use the `pactl` utility. In order to later remove a device, it is helpful to make a note of the module index allocated to it. The utility `pactl` returns that index on successful completion. It is also helpful to give the device a user-friendly name for use in the description displayed in graphical tools such as `pavucontrol` or other desktop sound control applications/widgets.

The device must first be connected before adding to PulseAudio. 

To load a playback (sink) device, set its internal name (used by command line tools such as `pactl` and `pacmd`), set its user-friendly description, and record its allocated module index, type:
```
MODULE=$(pactl load-module module-alsa-sink device='bluealsa_raw:DEV=XX:XX:XX:XX:XX:XX,PROFILE=a2dp' sink_name=MyFriendlyName sink_properties='device.description="My\ Friendly\ Description"')
```
(Note the use of "bluealsa_raw" as defined above in the device field, and the need to escape space characters with a backslash in the description field)


To remove the device from PulseAudio, type
```
pactl unload-module $MODULE
```

The procedure for a capture (source) device is the same, except to use 'source' in place of 'sink' in the commands:
```
MODULE=$(pactl load-module module-alsa-source device='bluealsa_raw:DEV=XX:XX:XX:XX:XX:XX,PROFILE=a2dp' source_name=MyFriendlyName source_properties='device.description="My\ Friendly\ Description"')
```

### 3. Set an appropriate display icon

It is also possible to set the display icon in the device properties - it will default to "audio-card" but you may prefer to use "audio-speakers-bluetooth", "audio-headphones-bluetooth", "audio-headset-bluetooth", or maybe just "bluetooth".

I could not get the load-module command to set more than one device property with PulseAudio version 11.1; but you can set the icon with a second command using the `pacmd` tool, for example:
```
pacmd update-sink-proplist MyFriendlyName device.icon_name=audio-headset-bluetooth
```

## Automating The Addition Of Bluealsa Devices to PulseAudio

### 1. Create D-Bus service

It is possible to automate the above procedure by running a service that listens for D-Bus PCMAdded and PCMRemoved events from bluealsa and invokes the above commands in response.

This script is a simple example to demonstrate how that might be done:
> Temporary note - the script will not work with current master branch until the version number is incremented above 2.1.0 as the d-bus API has changed since 2.1.0 was released. See below for edit required for current master.

```
#!/bin/bash

# an array to store pulseaudio module ids so they can be removed later
declare -A modules

# get device alias from Bluez
get_alias() {
	alias=$(dbus-send --print-reply=literal --system --dest=org.bluez \
	    /org/bluez/hci0/dev_$1 \
	    org.freedesktop.DBus.Properties.Get string:"org.bluez.Device1" string:"Alias")
	echo ${alias#   variant}
}

# add a device to PulseAudio
add_device() {
	alias="$(get_alias $1)"
	device="bluealsa_raw:DEV=${1//_/:},PROFILE=$2"
	mode=$3
	name=bluealsa.$3.$1.$2
	description="Bluetooth:\ ${alias// /\\ }\ ($2)"

	module_id=$(pactl load-module module-alsa-$mode device="'$device'" ${mode}_name="'$name'" ${mode}_properties="device.description='$description'")

	if [[ -n "$module_id" ]] ; then
		modules[$name]=$module_id
		pacmd update-${mode}-proplist $name device.icon_name=bluetooth
	fi
}

# remove a device from PulseAudio
remove_device() {
	name=bluealsa.$3.$1.$2
	module_id=${modules[$name]}
	if [[ -n "$module_id" ]] ; then
		pactl unload-module $module_id 2>/dev/null
		unset modules[$name]
	fi
}

# get list of connected devices
get_devices() {
	dbus-send --print-reply --system --dest=org.bluealsa \
		/org/bluealsa org.bluealsa.Manager1.GetPCMs 2>/dev/null | awk '
		addr && profile && mode {
			if (m == 1)
				printf("%s %s %s\n", addr, profile, mode)
			else {
				addr = ""
				profile = ""
				mode = ""
			}
		}
		!/variant/ && /object path/ {
			match($0, /dev_([[:xdigit:]_]+)\/(a2dp|sco|hfp|hsp)/, arr)
			if (RSTART > 0) {
				addr = arr[1]
				profile = arr[2]
				if (substr($0, length($0) - length(profile), length(profile)) == profile)
					reverse_mode = 1
				else
					profile = ""
				next
			}
			addr = ""
		}
		addr && /string "Mode/ {
			m = 1
			next
		}
		addr && /string "Transport"/ {
			t = 1
			next
		}
		m && /string/ {
			sub(/^.*string /,"")
			gsub("\"","")
			mode = $0
			if (reverse_mode) {
				if ($0 == "source") {
					mode = "sink"
				}
				else {
					mode = "source"
				}
			}
			next
		}
		m && /)/ {
			m = 0
			next
		}
		m && /]/ {
			m = 0
			next
		}
		t && /A2DP/ {
			profile = "a2dp"
			t = 0
			next
		}
		t && /HFP|HSP/ {
			profile = "sco"
			t = 0
			next
		}
		t && /)/ {
			t = 0
			next
		}
	'
}

add_initial_devices() {
	readarray -t devices < <(get_devices)
	for device in "${devices[@]}" ; do
		add_device $device
	done
}

# bluealsa changed its d-bus api after version 2.1.0
bluealsa_version=$(bluealsa --version)
case "$bluealsa_version" in
	0.*|1.*|2.0.*|2.1*)
	handle_add_event() {
		args=( $(echo "$1" | sed -ne "s#.*/dev_\([^/]*\)/\([^'][^']*\)'.*'Modes': <\[\([^]]*\)\].*#\1 \2 \3#p") )
		addr="${args[0]}"
		profile="${args[1]}"
		for ((i = 2; i < "${#args[@]}"; i++)); do
			mode="${args[$i]//,/}"
			mode="${mode//"'"/}"
			case $mode in
				'sink') add_device $addr $profile 'source' ;;
				'source') add_device $addr $profile 'sink' ;;
			esac
		done
	}
	handle_remove_event() {
		args=( $(echo "$1" | sed -ne "s#.*dev_\([^/]*\)/\([^']*\)'.*#\1 \2#p") )
		for mode in sink 'source' ; do 
			remove_device "${args[0]}" "${args[1]}" $mode
		done
	}

	;;
	*)
	handle_add_event() {
		args=( $(echo "$1" | sed -ne "s#.*<objectpath '/org/bluez/hci0/dev_\([^'][^']*\)'>.*'Transport': <'\([^'][^']*\)'>.*'Mode': <'\([^'][^']*\)'>.*#\1 \2 \3#p") )
		addr="${args[0]}"
		case "${args[1]}" in
			A2DP*) profile='a2dp' ;;
			HF*) profile='sco' ;;
		esac
		mode="${args[2]}"
		add_device "$addr" "$profile" "$mode"
	}
	handle_remove_event() {
		args=( $(echo "$1" | sed -ne "s#.*dev_\([^/]*\)/\([^/]*\)/\([^']*\)'.*#\1 \2 \3#p") )
		addr="${args[0]}"
		case "${args[1]}" in
			a2dp*) profile='a2dp' ;;
			hfp*) profile='sco' ;;
		esac
		mode="${args[2]}"
		remove_device "$addr" "$profile" "$mode"
	}
	;;
esac

# remove all devices if bluealsa service terminates
handle_service_stopped_event() {
	for module_id in "${modules[@]}" ; do
		pactl unload-module $module_id 2>/dev/null
		unset modules[$name]
	done
}

# create a temporary named pipe to communicate with dbus monitor
PIPE=$(mktemp -u)
mkfifo $PIPE
# attach it to unused file descriptor FD
exec {FD}<>$PIPE
# unlink the named pipe
rm $PIPE

# make sure the pipeline is shut down if this script interrupted
trap "kill %1; exec {FD}>&-; handle_service_stopped_event; exit 0" INT TERM

# start dbus monitor in background
gdbus monitor --system --dest org.bluealsa >&$FD &

# load initial set of connected devices
add_initial_devices

# now listen for connect signals
while read 
do
	case "$REPLY" in
		*PCMAdded*)
			handle_add_event "$REPLY"
			;;
		*PCMRemoved*)
			handle_remove_event "$REPLY"
			;;
		'The name org.bluealsa does not have an owner'*)
			handle_service_stopped_event
			;;
	esac
done  <&$FD
```

As a temporary hack for use with current master, edit the bluealsa version check from:
```
case "$bluealsa_version" in
	0.*|1.*|2.0.*|2.1*)
```
to:
```
case "$bluealsa_version" in
	0.*|1.*|2.0.*)
```

### 2. Run the D-Bus service whenever PulseAudio is running

If you are running PulseAudio within your desktop session and using systemd, then the above script (or your own improved service) can be launched whenever you log in to the desktop by enabling it as a systemd user service.

For example, if you install the above script as **/usr/local/bin/bluepulse.bash**, save the following systemd service file as:

**/usr/local/lib/systemd/user/bluepulse.service**
```
[Unit]
Description=Bluealsa PulseAudio Integration
BindsTo=pulseaudio.service
After=pulseaudio.service

[Service]
Type=simple
ExecStart=/usr/local/bin/bluepulse.bash
RestartSec=2
Restart=on-failure

[Install]
WantedBy=pulseaudio.service
```
Each user that wishes to use this service can then enable it to start at login with:
```
systemctl --user enable bluepulse.service
```
Systemd will now start the bluepulse service for that user whenever pulseaudio is started, and stop it when pulseaudio stops. 
