For most usage cases, the build-in defaults for A2DP codecs encoders should produce good trade-off between audio quality and connection stability. However, one can modify some of the encoders options (mostly affecting encoded audio bitrate) via `bluealsa` daemon command line options.

### SBC

- `--sbc-quality=NB` specifies encoder quality, where `NB` can be one of:

  - `0` - low audio quality (mono: 114 kbps, stereo: 213 kbps)
  - `1` - medium audio quality (mono: 132 kbps, stereo: 237 kbps)
  - `2` - high audio quality (mono: 198 kbps, stereo: 345 kbps) (**default**)
  - `3` - SBC Dual Channel HD (SBC XQ) (452 kbps)

### MP3 (LAME MP3 Encoder)

- `--mp3-quality=NB` selects LAME encoder internal algorithm. True quality is determined by the bitrate but this option will effect quality by selecting expensive or cheap algorithm. The `NB` can be one of:

  - `0` - best quality, but requires a lot of CPU power
  - ...
  - `5` - good quality, fast (**default**)
  - ...
  - `9` - worst quality, very fast

- `--mp3-vbr-quality=NB` specifies variable bit rate (VBR) quality, where `NB` can be one of:

  - `0` - highest quality VBR mode
  - `1` - higher quality VBR mode
  - `2` - high quality VBR mode (**default**)
  - ...
  - `9` - lowest quality VBR mode

### AAC (Fraunhofer FDK AAC)

- `--aac-afterburner` enables Fraunhofer AAC afterburner feature, which is a type of analysis by synthesis algorithm. This feature increases the audio quality by the cost of increased processing power and overall memory consumption.

- `--aac-latm-version=NB` allows to specify LATM syntax version used for AAC audio transport. The `NB` can be one of:

  - `0` - LATM syntax specified by ISO-IEC 14496-3 (2001), should work with all older BT devices
  - `1` - LATM syntax specified by ISO-IEC 14496-3 (2005), should work with newer BT devices (**default**)

- `--aac-vbr-mode=NB` specifies encoder variable bit rate (VBR) quality, or disables it. The `NB` can be one of:

  - `0` - disables variable bit rate mode and uses constant bit rate specified by the A2DP AAC configuration
  - `1` - lowest quality VBR mode (mono: 32 kbps, stereo: 40 kbps)
  - `2` - low quality VBR mode (mono: 40 kbps, stereo: 64 kbps)
  - `3` - medium quality VBR mode (mono: 56 kbps, stereo: 96 kbps)
  - `4` - high quality VBR mode (mono: 72 kbps, stereo: 128 kbps) (**default**)
  - `5` - highest quality VBR mode (mono: 112 kbps, 192 kbps)

### LDAC (Sony LDAC Encoder)

- `--ldac-abr` enables adaptive bit rate, which will dynamically adjust encoder quality based on the connection stability.
- `--ldac-eqmid=NB` specifies encoder quality, where `NB` can be one of:

  - `0` - high quality (44.1 kHz: 909 kbps, 48 kHz: 990 kbps)
  - `1` - standard quality (44.1 kHz: 606 kbps, 48 kHz: 660 kbps) (**default**)
  - `2` - mobile quality (44.1 kHz: 303 kbps, 48 kHz: 330 kbps)