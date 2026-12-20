# Installed into each box as /etc/profile.d/00-box-profile.sh (see the
# init_hooks in distrobox.ini). Edit it here; boxes pick up changes on their
# next start. Runs in login shells (interactive "distrobox enter"), not for
# "distrobox enter <box> -- cmd", which uses a plain "sh -c".
#
# 1. GPU: if the box has the host's NVIDIA driver (nvidia=true in distrobox.ini
#    and an NVIDIA GPU on the host), render OpenGL on it. On laptops this is
#    PRIME render offload; without it, old Mesa versions (e.g. in humble) may
#    not support a new Intel iGPU and fall back to llvmpipe (very slow RViz).
#    Without an NVIDIA driver nothing is set and Mesa is used as usual.
#
# 2. Host ROS: distrobox enter passes the host shell's environment into the
#    box. If the host has ROS sourced (e.g. jazzy), the box's ~/.bashrc would
#    source its own ROS on top of it and mix both. Remove the host's ROS state
#    here, before ~/.bashrc runs, so the box starts clean like a fresh Ubuntu
#    login.

# Only inside a distrobox (CONTAINER_ID is set by distrobox enter).
if [ -n "${CONTAINER_ID:-}" ]; then
	# 1. GPU (values already set, e.g. by the user, are kept).
	if [ -e /dev/nvidiactl ] && ldconfig -p 2>/dev/null | grep -q 'libGLX_nvidia\.so\.0'; then
		export __NV_PRIME_RENDER_OFFLOAD="${__NV_PRIME_RENDER_OFFLOAD:-1}"
		export __GLX_VENDOR_LIBRARY_NAME="${__GLX_VENDOR_LIBRARY_NAME:-nvidia}"
	fi

	# 2. Host ROS.
	# Install prefixes from the host's ROS setup: /opt/ros/* and workspaces.
	_chr_prefixes="$(printf '%s:%s:%s:/opt/ros' "${AMENT_PREFIX_PATH:-}" \
		"${CMAKE_PREFIX_PATH:-}" "${COLCON_PREFIX_PATH:-}" |
		tr ':' '\n' | grep '^/opt/ros/\|/install\(/\|$\)' | sort -u)"

	# Print the colon list $1 without entries under one of the prefixes.
	_chr_strip() {
		printf '%s\n' "$1" | tr ':' '\n' | awk -v p="${_chr_prefixes}" '
			BEGIN { n = split(p, pre, "\n") }
			$0 == "" { next }
			{ for (i = 1; i <= n; i++)
				if (pre[i] != "" && (index($0, pre[i] "/") == 1 || $0 == pre[i])) next
			  out = out (out == "" ? "" : ":") $0 }
			END { print out }'
	}

	for _chr_v in PATH LD_LIBRARY_PATH PYTHONPATH PKG_CONFIG_PATH CMAKE_PREFIX_PATH; do
		eval "_chr_val=\${${_chr_v}:-}"
		[ -n "${_chr_val}" ] || continue
		_chr_val="$(_chr_strip "${_chr_val}")"
		if [ -n "${_chr_val}" ]; then
			eval "export ${_chr_v}=\"\${_chr_val}\""
		else
			unset "${_chr_v}"
		fi
	done

	# ROS, ament, colcon, RMW and Gazebo variables (ROS_DISTRO, ROS_DOMAIN_ID,
	# AMENT_PREFIX_PATH, COLCON_LOG_PATH, GZ_SIM_RESOURCE_PATH, ...).
	for _chr_v in $(env | sed -n 's/^\(\(ROS\|RMW\|RCUTILS\|AMENT\|COLCON\|GZ\|IGN\)_[A-Za-z0-9_]*\)=.*/\1/p'); do
		unset "${_chr_v}"
	done

	unset _chr_prefixes _chr_v _chr_val
	unset -f _chr_strip
fi
