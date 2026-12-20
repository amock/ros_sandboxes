# ROS Sandboxes

ROS 2 boxes (`humble`, `jazzy`, `lyrical`) built with [distrobox](https://distrobox.it).
Inside, they work like a native ROS install, and RViz renders on the NVIDIA GPU
if the host has one.

## Requirements

- distrobox and podman (or docker)
- Optional: an NVIDIA GPU with the proprietary driver on the host

## Setup

```bash
git clone <this repo> ~/ros_sandboxes
cd ~/ros_sandboxes
distrobox assemble create -n humble    # or leave out -n to create all boxes
distrobox enter humble                 # the first start installs packages; takes a while
```

Inside the box, load ROS from its `~/.bashrc`, as on a normal Ubuntu system:

```bash
echo 'source /opt/ros/humble/setup.bash' >> ~/.bashrc
```

Each box's home folder is `~/ros_sandboxes/<box>/`. That folder is kept when
a box is recreated, but anything you installed inside the box is lost. To keep
a package, add it to `distrobox.ini` and recreate the box with
`distrobox assemble create --replace -n <box>`.

After moving or renaming this folder, recreate the boxes and rebuild the
colcon workspaces in them (`rm -rf build install log`).

More details (GPU, host ROS environment, troubleshooting) are in
[create_distrobox_with_gpu.md](create_distrobox_with_gpu.md).
