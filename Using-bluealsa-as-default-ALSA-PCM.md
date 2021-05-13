It is possible to use a BlueALSA device as the default for ALSA, but with
certain limitations. The main issue is that bluetooth devices are not always
connected, so it may be necessary to define a "fallback" to the local soundcard
to ensure there is always a default.

Another issue is that a BlueALSA PCM does not support multiple client
connections, and there is no equivalent to the "dmix" plugin for use with
BlueALSA. So you need to be sure that only one process at a time has the default
audio device open.

Thirdly, if you require that an active stream can continue to run uninterrupted
when a bluetooth device disconnects by switching to the soundcard, then you will
be disappointed. That is beyond the capabilities of ALSA alone, and you will
have to resort to using an audio server such as PulseAudio or Pipewire.

Finally, some applications just do not properly implement the libasound API
where a PCM device is unplugged. When an API call returns the error code ENODEV
("No such device") the only correct action for the application is to close its
handle on the PCM. Some do not this, so cannot recover from disconnection of
a bluetooth device. There is nothing that BlueALSA or ALSA can do about this;
the only work-around is to quit then re-start the application.

If your system can work within these limtations, and you can tolerate some
manual intervention, then the ideas presented here may be helpful. We consider
only A2DP playback devices here in order to keep the presentation simple; but
the same principles can also be applied to capture devices and possibly SCO
profile too.

This article relies on features that are in the current bluez-alsa development
code, but have not yet appeared in any releases. So you will have to build
from source to use these examples.

## Simple Example

The simplest possible case is just to override the definition of the default
device. To have bluealsa as default for playback, but use the soundcard for
capture, put the following into your ~/.asoundrc file:
```
pcm.!default {
	type asym
	capture.pcm cards.pcm.default
	playback.pcm bluealsa
	hint.description "Capture: sysdefault, Playback: BlueALSA Bluetooth
Default Audio Device"
	}
}

ctl.!default {
	type bluealsa
	hint.description "Default control device (BlueALSA Bluetooth)"
}
```
The above will cause the BlueALSA mixer to be default for both playback _and
capture_. It is not possible to define separate defaults for `ctl` devices. Omit
the `ctl.!default` definition if you prefer.

Now this is fine until the bluetooth device disconnects. Then there will be no
default playback device. So next we consider how to introduce a "fallback".

## Improving Useability

We can edit our ~/.asoundrc file every time the bluetooth device connects or
disconnects, but even with some automation this can be unreliable - and if an
ALSA configuration file is corrupted this can make all devices unusable.

So we try to avoid edits and instead use symbolic links to point to different
files as needed. Rather than maintaining two complete versions of ~/.asoundrc,
we separate out the bluealsa defaults and have a single ~/.asoundrc file that
can be used in all cases.

The BlueALSA specific configuration can be stored in a file called
`~/.asoundrc-bluealsa`

```
bluealsa.default {
	pcm {
		name pcm.bluealsa
		description "Bluealsa Bluetooth"
	}
	ctl.type bluealsa
}
```

We put the following into our `~/.asoundrc`

```
bluealsa.default.link {
	@func concat
	strings [
		{
			@func getenv
			vars [ HOME ]
			default "/tmp"
		}
		"/.asoundrc-default"
	]
}

pcm.!default {
	type asym
	capture.pcm cards.pcm.default
	playback.pcm {
		@func refer
		file {
			@func refer
			name bluealsa.default.link
		}
		name "bluealsa.default.pcm.name"
		default "cards.pcm.default"
	}
	hint.description {
		@func concat 
		strings [
			"Capture: sysdefault, Playback: "
			{
				@func refer
				name "bluealsa.default.pcm.description"
				default "sysdefault"
			}
			"
Default Audio Device"
		]
	}
}

ctl.!default {
	@func refer
	file {
		@func refer
		name bluealsa.default.link
	}
	name "bluealsa.default.ctl"
	default {
		@func refer
		name ctl.sysdefault
	}
	hint.description "Default control device"
}
```

Now the definition of `pcm.default` depends on the contents of a file called
`~/.asoundrc-default`.

If we create a symbolic link of this name pointing to
`~/.asoundrc-bluealsa` then the default device will be `bluealsa`. If we point
the symbolic link at `/dev/null` then the default device reverts to the system
default.

## Application Considerations

Applications using libasound normally read in the ALSA configuration when
the first device is opened, and then refer to that cached configuration if they
later open or re-open devices. So once an application has started, it will not
see later changes to the definition of `pcm.default`. So using the above
configuration alone it will be necessary to stop and restart every audio
application when a bluetooth device connects or disconnects. We can improve on
this by using an environment variable that changes libasound's default
behaviour.

When an application opens a device, libasound will update its configuration by
checking the timestamp on its core configuration file(s). These files are set
in an environment variable `ALSA_CONFIG_PATH`. If that variable is not set,
libasound uses a built-in default, usually `/usr/share/alsa/alsa.conf`. We can
include our bluetooth defaults in the core configuration by including the
symbolic link file above in the `ALSA_CONFIG_PATH`. We need to make sure that
the ALSA core configuration is also included. So we export in our environment:

`ALSA_CONFIG_PATH=/usr/share/alsa/alsa.conf:$HOME/.asoundrc-default`

This variable must be defined in the environment of every application that uses
libasound. For command-line applications it can be set in the users `~/.bashrc`
(or equivalent for other shells). For GUI desktop launchers, consult the
documentation for your system.

Now every time an application opens the `default` device, libasound will update
its definition of `pcm.default` and the application will hopefully be given the
correct device. It is important that the application closes then re-opens the
`default` device for this to work - not all applications do this.

## Automation

The above is as far as we can go using ALSA components alone. To have the 
default device updated automatically requires some external program to
modify our symbolic link.

The BlueALSA service emits D-Bus `PCMAdded` and `PCMRemoved` signals which can
be used to provide some automation here.

As a very simple example we can use a script that uses the `bluealsa-cli`
utility to listen for the bluealsa signals and then manage the symbolic link
according to whether any A2DP sinks are connected.
 
```shell
#!/bin/bash

# create a temporary named pipe to communicate with bluealsa-cli monitor
FIFO_PATH=$(mktemp -u)
mkfifo $FIFO_PATH
# attach it to unused file descriptor FIFO_FD
exec {FIFO_FD}<>$FIFO_PATH
# unlink the named pipe
rm $FIFO_PATH

# make sure the pipeline is shut down if this script interrupted
trap "kill %1; exec {FIFO_FD}>&-; ln -sf /dev/null ~/.asoundrc-default; exit 0" INT TERM

# start bluealsa-cli monitor in background
stdbuf --output=L bluealsa-cli --quiet monitor >&$FIFO_FD &

until false; do
	if [[ $(bluealsa-cli --quiet list-pcms | grep -Ec '/a2dp(src|sink)/sink$') -gt 0 ]] ; then
		ln -sf ~/.asoundrc-bluealsa ~/.asoundrc-default
	else
		ln -sf /dev/null ~/.asoundrc-default
	fi
	read
done <&$FIFO_FD
```

This script should be run in the background when the user logs in so that the
symbolic link is always kept updated and ready for use.
