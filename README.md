# NWN:EE audio device follow fix

Neverwinter Nights: Enhanced Edition picks its audio output once, at launch.
If your Bluetooth headset disconnects and reconnects, or you switch the
Windows default output while playing, the game keeps playing through the old
device until you restart it.

This project is a patched build of [OpenAL Soft](https://github.com/kcat/openal-soft)
(the audio library NWN:EE ships as `bin\win32\OpenAL32.dll`) that moves the
game's audio to whatever Windows makes the default output, while the game is
running. No restart needed.

**Status:** prototype. Tested on one Windows PC with NWN:EE 8193.37-17
(Steam): turning a Bluetooth headset off and back on now moves the game's sound
back to the headset. Not yet tested on other PCs, headsets, or the
Beamdog/GOG versions.

## Install (players)

1. Download the zip from [Releases](../../releases) and extract it anywhere.
2. Close Neverwinter Nights.
3. Double-click `install.cmd`.

The installer finds Steam installs automatically and keeps a backup of the
game's original file as `OpenAL32.dll.original`. For other installs run:

```
powershell -ExecutionPolicy Bypass -File install.ps1 -GameDir "D:\path\to\Neverwinter Nights"
```

**Undo:** double-click `uninstall.cmd`, or use Steam's *Verify integrity of
game files*.

### Manual install (copy one file)

1. Download just `OpenAL32.dll` from [Releases](../../releases).
2. Close Neverwinter Nights and open the game's `bin\win32` folder. On a
   default Steam install that is
   `C:\Program Files (x86)\Steam\steamapps\common\Neverwinter Nights\bin\win32`
3. Rename the existing `OpenAL32.dll` to `OpenAL32.dll.original`.
4. Copy the downloaded `OpenAL32.dll` into the folder.

To undo, delete the new `OpenAL32.dll` and rename the original back. Leave
`soft_oal.dll` alone; the game doesn't load it.

**Game updates:** a Steam update or file verification puts the original DLL
back. Install again afterwards.

The DLL isn't code-signed, so Windows SmartScreen or antivirus may warn about
it. You can check the download against the SHA-256 in the release notes, or
build it yourself (see below).

## How it works

The patch (`patches/follow-default-device.patch`, about 230 lines in
`alc/alc.cpp` and `alc/events.cpp`) applies to OpenAL Soft 1.25.2:

- A playback device the game opens as "the default device" is remembered.
- OpenAL Soft already gets default-device-changed notifications from Windows
  (WASAPI `IMMNotificationClient`). The patch adds a hook that only sets a
  flag from that notification thread.
- A separate worker thread waits about 400 ms for the change to settle, then
  calls `alcReopenDeviceSOFT(device, NULL, <last attributes the game used>)`.
  This moves the existing device to the new output, keeping the game's
  contexts, sources and buffers. The reopen is never done on the notification
  thread, where it would deadlock.
- If the game is already on the current default and connected, nothing
  happens. A failed reopen (endpoint not ready yet) is retried at 0.5, 1, 2
  and 4 seconds.
- Devices the game opens by a specific name are left alone.

This is the same technique as
[threerings/nenya#12](https://github.com/threerings/nenya/pull/12), done inside
the library because NWN:EE doesn't call the reopen extension itself.

### Turning it off or debugging

- Disable without uninstalling: set the environment variable
  `ALSOFT_FOLLOW_DEFAULT=0`, or add `follow-default-device = false` under
  `[general]` in `alsoft.ini`.
- Log: set `ALSOFT_LOGLEVEL=3` and `ALSOFT_LOGFILE=C:\path\oal.log` before
  starting the game, then look for `Follow-default:` lines.

## Building

Requires Docker on Linux. The build cross-compiles with mingw-w64 and links
the C/C++ runtime statically, so the DLL depends only on standard Windows
system DLLs.

```
git clone --recurse-submodules https://github.com/Ir0nWaffle/nwn-openal-follow.git
cd nwn-openal-follow
./build.sh
```

Output: `dist/OpenAL32.dll` and `dist/OpenAL32.dll.sha256`. `openal-soft/` is
a submodule pinned to the upstream `1.25.2` tag; `build.sh` copies it, applies
`patches/*.patch`, and builds. Rebuilt binaries come from identical source but are
not byte-identical to the release DLL.

## License

OpenAL Soft is licensed under the GNU LGPL, version 2 or later. This patch and
the build and install scripts are released under the same terms. See
[LICENSE](LICENSE). The full corresponding source for the released DLL is this
repository plus the pinned submodule.

Neverwinter Nights is a trademark of its owners. This project is not
affiliated with Beamdog or the OpenAL Soft project.
