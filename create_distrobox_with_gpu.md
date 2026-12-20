# ROS 2 distroboxes with GPU rendering

Creates ROS 2 boxes (`humble`, `jazzy`, `lyrical`) with [distrobox](https://distrobox.it)
that feel like a native ROS install. RViz and other OpenGL apps render on the
NVIDIA GPU when there is one, without setting anything by hand.

## Files

| File | What it is |
| --- | --- |
| `distrobox.ini` | Definition of the boxes: image, packages, GPU settings |
| `box-profile.sh` | Runs when you enter a box: GPU setup, removes the host's ROS environment |
| `<box name>/` | Home folder of each box (created on first use) |

## Requirements

- Linux with distrobox (tested with 1.7.0) and podman (or docker).
- Any GPU. With an NVIDIA GPU and the proprietary driver on the host, OpenGL
  renders on it (tested on a laptop with an Intel iGPU + NVIDIA RTX 4050,
  driver 580). Without one, the boxes use Mesa as usual.
- Disk space: a few GB per image, plus the installed packages.

## Create

Clone this folder anywhere, then run distrobox's own command from inside it:

```bash
cd <this folder>
distrobox assemble create --replace              # all boxes
distrobox assemble create --replace -n humble    # one box
distrobox enter humble
```

`--replace` removes and recreates a box that already exists, without asking.
The first `distrobox enter` installs the additional packages (takes a while,
once).

Each box's home is `<this folder>/<box name>` (`distrobox.ini` uses `$PWD`,
the folder you run `distrobox assemble` from). If you move the folder, recreate
the boxes (see Troubleshooting: the old boxes can't start any more). The home is kept when a box is recreated
(`.bashrc`, workspaces, settings). Anything installed *inside* a box (apt, pip)
is lost on recreate, so add it to `distrobox.ini` instead:
`additional_packages` for apt packages, `init_hooks` for other commands (pip, ...).

## Adapting `distrobox.ini`

Each box has "base" lines (GPU rendering, zenoh RMW, a few tools) and "extras"
lines (packages for our projects). Delete or change the extras freely. To add a
box, copy a section and change its name, image and packages.

## How the GPU part works

Each box is created with `--nvidia`, which makes the host's NVIDIA driver
available in the box (and does nothing without one). When you enter a box,
`box-profile.sh` checks for that driver and, if it's there, sets:

```
__NV_PRIME_RENDER_OFFLOAD=1
__GLX_VENDOR_LIBRARY_NAME=nvidia
```

They make GLX render on the NVIDIA GPU (PRIME render offload). Without an
NVIDIA driver they aren't set and apps in the box use Mesa. Like the host ROS cleanup
below, this applies to shells opened with `distrobox enter`. Old Mesa versions (e.g. in humble) may not support a
new Intel iGPU and fall back to llvmpipe: software rendering, very slow RViz.

## Check

```bash
distrobox enter humble
glxinfo -B | grep -E "OpenGL (renderer|version)"   # NVIDIA ..., OpenGL 4.6
rviz2                                                # log: "OpenGl version: 4.6"
nvidia-smi                                           # (on the host) lists rviz2
```

## apt tab completion

The ROS images ship `/etc/apt/apt.conf.d/docker-clean`, which turns off apt's
package cache and deletes it after every apt run, so `apt install <TAB>`
completes nothing. A base `init_hooks` line in each box deletes that file and
builds the cache from the package lists already in the box (no download).

## Host ROS environment

`distrobox enter` passes the host shell's variables into the box. If the host
has ROS sourced (say jazzy) and the box's `~/.bashrc` sources humble, both would
mix (`AMENT_PREFIX_PATH` with both distros, jazzy's `/opt/ros/jazzy/bin` in
`PATH`, ...). A base `init_hooks` line copies `box-profile.sh` to
`/etc/profile.d/` in each box. It runs before `~/.bashrc` and removes the
`ROS_*`, `AMENT_*`, `COLCON_*`, `RMW_*`, `GZ_*` variables and the ROS entries
in `PATH`, `LD_LIBRARY_PATH` and `PYTHONPATH`. Everything else stays (CUDA paths,
your tools). Load ROS in each box's `~/.bashrc`, as on a normal Ubuntu system.

It only runs for an interactive `distrobox enter <box>`. With
`distrobox enter <box> -- cmd` distrobox uses a plain `sh -c`, so wrap the
command in a login shell to get the same clean environment plus the box's ROS:
`distrobox enter humble -- bash -lic 'ros2 topic list'`.

## Troubleshooting

- **A box won't start and `distrobox rm` or `assemble create --replace` fails**
  (e.g. after moving this folder: "cannot stat `<old folder>/<box>`", or
  "Cannot fork"): `distrobox rm` has to start the box to clean up, so remove
  the container with `podman rm -f <box>` and run
  `distrobox assemble create -n <box>`. The home folder stays.
- **`distrobox enter <box> -- sh -c '...'` gives "Syntax error":** distrobox
  1.7 breaks on parentheses in inline commands. Put the commands in a script
  file and run `distrobox enter <box> -- bash /path/to/script.sh`.
