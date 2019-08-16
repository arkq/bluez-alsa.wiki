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
ProtectSystem=yes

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

If bluealsa is not enabled at boot, you can start it with:

`$ sudo systemctl start bluealsa.service`

Notes
-----
1. If the bluealsa daemon is not running when a client attempts to connect, then dbus will start it automatically.
However, in this case no bluetooth audio devices will yet be connected, so the client request will fail.
2. The use of "dbus-org.bluez.service" and "bluetooth.target" in the systemd unit file above should work in the majority of cases; but note that a particular distribution may choose to use different names, and in that case you would have to consult the documentation for your distribution.
