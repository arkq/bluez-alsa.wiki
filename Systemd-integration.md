Using bluealsa with systemd
===========================

To manage bluealsa with systemd, create the following two files:

**/etc/systemd/system/bluealsa.service**
```
[Unit]
Description=Bluealsa daemon
Documentation=https://github.com/Arkq/bluez-alsa/
After=dbus-org.bluez.service
Requires=dbus-org.bluez.service

[Service]
Type=dbus
BusName=org.bluealsa
EnvironmentFile=-/etc/default/bluealsa
ExecStart=/usr/bin/bluealsa $OPTIONS
Restart=on-failure
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
PrivateDevices=true
RemoveIPC=true
RestrictAddressFamilies=AF_UNIX AF_BLUETOOTH
; Also non-privileged can user be used
; this example assumes a user and group called 'bluealsa' exist
;User=bluealsa
;Group=bluealsa
;NoNewPrivileges=true

[Install]
WantedBy=bluetooth.target
```

**/usr/share/dbus-1/system-services/org.bluealsa.service**
```
[D-BUS Service]
Name=org.bluealsa
Exec=/bin/false
User=root
SystemdService=bluealsa.service
```

If you wish to pass some command-line options to bluealsa when it starts, define the environment variable OPTIONS in the file:

**/etc/default/bluealsa**

For example: `OPTIONS="-p a2dp-source -p a2dp-sink"`


Inform systemd of the new service by:

`$ sudo systemctl daemon-reload`

... and if required enable it at boot with:

`$ sudo systemctl enable bluealsa.service`

On some systems the dbus change can be made effective by:

`$ sudo systemctl reload dbus.service`

However, on my Ubuntu system this has no effect on dbus and it appears to be necessary
to reboot in order to change the dbus configuration.

If you choose not to enable bluealsa at boot, you can start it with:

`$ sudo systemctl start bluealsa.service`

Notes
-----
1. If the bluealsa daemon is not running when a client attempts to connect, then dbus will start it automatically.
However, in this case no bluetooth audio devices will yet be connected, so the client request will fail.
2. The use of "dbus-org.bluez.service" and "bluetooth.target" in the systemd unit file above should work in the majority of cases; but note that a particular distribution may choose to use different names, and in that case you would have to consult the documentation for your distribution.
3. If you want the bluealsa daemon to run under a dedicated account (i.e. non-root), you should also modify dbus configuration. Modify the file `/etc/dbus-1/system.d/bluealsa.conf` with this content:

```
<!DOCTYPE busconfig PUBLIC
 "-//freedesktop//DTD D-BUS Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>

    <policy user="bluealsa">
        <allow own_prefix="org.bluealsa"/>
        <allow send_destination="org.bluealsa"/>
        <allow send_destination="org.bluez"/>
    </policy>

    <policy group="audio">
        <allow send_destination="org.bluealsa"/>
    </policy>

</busconfig>
```