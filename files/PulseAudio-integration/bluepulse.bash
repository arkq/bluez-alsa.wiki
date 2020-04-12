#!/bin/bash

# revision 0.1

declare -A device_type

# select which device types to load into pulseaudio
# outputs (speakers, headphones) are "sinks"
# inputs (microphones) are "sources"
# either comment out lines with unwanted types, or set value to "no"
device_type[a2dp_sink]=yes
device_type[a2dp_source]=yes
device_type[sco_sink]=yes
device_type[sco_source]=yes

# experiment with these values if you experience underruns/overruns
FRAGMENTS=1
FRAGMENT_MSEC=5

# change this if you wish to use a different icon
ICON_NAME="bluetooth"

declare -A formats
formats[8]=u8
formats[32784]=s16le
formats[32792]=s24le

declare -A sample_size
sample_size[u8]=1
sample_size[s16le]=2
sample_size[s24le]=3

# an array to store pulseaudio module ids so they can be removed later
declare -A modules

awk_parse_dbus_message='
	/member=PCMAdded/   { added = 1; next; }
	/member=PCMRemoved/ { removed = 1; next; }
	/member=NameOwnerChanged/ { printf("ServiceStopped\n"); fflush(); next; }
	!/variant/ && /object path/ {
		match($0, /dev_([[:xdigit:]_]+)\/(a2dp|sco|hfp|hsp)(.*)/, arr)
		if (RSTART > 0) {
			brackets = 0
			addr = arr[1]
			profile = arr[2]
			if (removed) {
				if (profile ~ /hfp|hsp/)
					profile = "sco"
				if (arr[3] ~ /source/)
					printf("PCMRemoved %s %s %s\n", addr, profile, "source")
				else if (arr[3] ~ /sink/)
					printf("PCMRemoved %s %s %s\n", addr, profile, "sink")
				else {
					printf("PCMRemoved %s %s %s\n", addr, profile, "source")
					printf("PCMRemoved %s %s %s\n", addr, profile, "sink")
				}
				fflush()
				removed = 0
				next
			}
			if (substr($0, length($0) - length(profile), length(profile)) == profile)
				reverse_mode = 1
			else
				profile = ""
			split("", modes)
			format = ""
			channels = ""
			sampling = ""
			next
		}
	}
	/string "Transport"/ { t = 1; next; }
	/string "Mode/       { m = 1; next; }
	/string "Format"/    { f = 1; next; }
	/string "Channels"/  { c = 1; next; }
	/string "Sampling"/  { s = 1; next; }
	t && /A2DP/    { profile = "a2dp"; t = 0; next; }
	t && /HFP|HSP/ { profile = "sco"; t = 0; next; }
	m && /string/ {
		sub(/^.*string /,"")
		gsub("\"","")
		if (reverse_mode) {
			if ($0 == "source") {
				modes[length(modes)] = "sink"
			}
			else {
				modes[length(modes)] = "source"
			}
		}
		else
			modes[length(modes)] = $0
		next
	}
	f && /uint16/ { format = $NF; f = 0; next; }
	c && /byte/   { channels = $NF; c = 0; next; }
	s && /uint32/ { sampling = $NF; s = 0; next; }
	m && /)/ { m = 0; next; }
	m && /]/ { m = 0; brackets--; next; }
	t && /)/ { t = 0; next; }
	f && /)/ { f = 0; next; }
	c && /)/ { c = 0; next; }
	s && /)/ { s = 0; next; }
	/\[/ { brackets++; next; }
	addr && /]/ && (--brackets == 0) {
		if (addr && profile && length(modes) && format && channels && sampling) {
			for (i in modes) {
				if (added)
					printf("PCMAdded ")
				printf("%s %s %s %s %s %s\n", addr, profile, modes[i], format, channels, sampling)
			}
			fflush()
			added = 0
		}
	}
'

# get device alias from Bluez
get_alias() {
	alias=$(dbus-send --print-reply=literal --system --dest=org.bluez \
	    /org/bluez/hci0/dev_$1 \
	    org.freedesktop.DBus.Properties.Get string:"org.bluez.Device1" string:"Alias")
	echo ${alias#   variant}
}

# add a device to PulseAudio
add_device() {
echo "\$2: $2, \$3: $3, \${device_type[$2_$3]}: ${device_type[$2_$3]}"
	[[ "${device_type[$2_$3]}" = "yes" ]] || return

	alias="$(get_alias $1)"
	device="bluealsa_raw:DEV=${1//_/:},PROFILE=$2"
	mode=$3
	name=bluealsa.$3.$1.$2
	description="Bluetooth:\ ${alias// /\\ }\ ($2)"
	addr="$1"
	format=${formats[$4]}
	[[ -n "$format" ]] || return
	channels=$5
	rate=$6
	fragment_size=$(( $FRAGMENT_MSEC * ${sample_size[$format]} * $channels * $rate / 1000 ))

	module_id=$(pactl load-module "module-alsa-$mode" "format='$format'" "rate='$rate'" "channels='$channels'" "fragments='$FRAGMENTS'" "fragment_size='$fragment_size'" "fixed_latency_range='true'" "device='$device'" "${mode}_name='$name'" "${mode}_properties=device.description='$description'device.icon_name=$ICON_NAME")

	[[ -n "$module_id" ]] && modules[$name]=$module_id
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
		/org/bluealsa org.bluealsa.Manager1.GetPCMs 2>/dev/null | gawk "$awk_parse_dbus_message"
}

handle_device_added_event() {
	shift
	add_device "$@"
}

handle_device_removed_event() {
	shift
	remove_device "$@"
}

add_initial_devices() {
	readarray -t devices < <(get_devices)
	for device in "${devices[@]}" ; do
		add_device $device
	done
}

# remove all devices if bluealsa service terminates
handle_service_stopped_event() {
        for name in "${!modules[@]}" ; do
                pactl unload-module ${modules[$name]} 2>/dev/null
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
dbus-monitor --system "type='signal',sender='org.bluealsa',interface='org.bluealsa.Manager1'" "sender='org.freedesktop.DBus',member='NameOwnerChanged',arg0='org.bluealsa',arg2=''" 2>/dev/null | gawk "$awk_parse_dbus_message" >&$FD &

# load initial set of connected devices
add_initial_devices

# now listen for connect signals
while read 
do
	case "$REPLY" in
		PCMAdded*)
			handle_device_added_event $REPLY
			;;
		PCMRemoved*)
			handle_device_removed_event $REPLY
			;;
		ServiceStopped*)
			handle_service_stopped_event
			;;
	esac
done  <&$FD

