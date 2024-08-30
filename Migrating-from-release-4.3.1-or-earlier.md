This document describes the changes that need to be made to migrate from
release 4.3.1 or earlier to the current development version.

## Core components renames

The following core components have been renamed:

- `/usr/bin/` { `bluealsa` => `bluealsad` }
- `/usr/bin/` { `bluealsa-cli` => `bluealsactl` }
- `/usr/share/dbus-1/system.d/` { `bluealsa.conf` => `org.bluealsa.conf` }

Depending on the installation method, the configuration files might have been
installed in different locations. If bluez-alsa was installed from the source,
the best way to perform the migration is to remove the old installation and
install the new one from scratch.

There were also some changes in the configuration file options. From now on,
the `bluealsactl` (formerly `bluealsa-cli`) is enabled by default. In order to
disable it, one should use the ` --disable-ctl` option during the configuration
step.