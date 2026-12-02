#!/bin/bash
# Shared path resolvers.
# Priority: explicit env var -> .env value -> default.

resolve_path_from_env_file() {
    local key="$1"
    local default_value="$2"
    local project_dir="${3:-}"
    local env_file value

    if [[ -z "$project_dir" ]]; then
        project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    fi

    env_file="$project_dir/.env"
    value="${!key:-}"

    if [[ -z "$value" && -f "$env_file" ]]; then
        value="$(sed -n "s/^${key}=//p" "$env_file" | head -1)"
    fi

    value="${value%\"}"
    value="${value#\"}"
    value="${value%\'}"
    value="${value#\'}"
    value="${value:-$default_value}"
    value="${value/#\~/$HOME}"

    printf '%s\n' "$value"
}

resolve_media_dir() {
    local project_dir="${1:-}"
    resolve_path_from_env_file "MEDIA_DIR" "$HOME/Media" "$project_dir"
}

resolve_config_dir() {
    local project_dir="${1:-}"
    resolve_path_from_env_file "CONFIG_DIR" "$HOME/home-media-stack/config" "$project_dir"
}

resolve_media_share_url() {
    local project_dir="${1:-}"
    resolve_path_from_env_file "MEDIA_SHARE_URL" "" "$project_dir"
}

get_env_value_from_project() {
    local key="$1"
    local project_dir="${2:-}"
    local env_file

    if [[ -z "$project_dir" ]]; then
        project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    fi

    env_file="$project_dir/.env"
    if [[ ! -f "$env_file" ]]; then
        return 0
    fi

    sed -n "s/^${key}=//p" "$env_file" | head -1
}

media_dir_requires_mount() {
    local project_dir="${1:-}"
    local media_dir

    media_dir="$(resolve_media_dir "$project_dir")"
    [[ "$media_dir" == /Volumes/* ]]
}

# Run a command with a time limit.
# Usage: run_with_timeout SECONDS OUTFILE COMMAND [ARGS...]
# stdout+stderr go to OUTFILE (use /dev/null to discard). Returns the command's
# exit status, or 124 if it was still running at the deadline. Output goes to a
# file rather than a pipe so a process stuck on a dead network mount cannot hold
# a command substitution open and freeze the caller.
run_with_timeout() {
    local seconds="$1" outfile="$2" pid ticks=0
    shift 2

    ( exec "$@" >"$outfile" 2>&1 ) &
    pid=$!

    while kill -0 "$pid" 2>/dev/null; do
        if (( ticks >= seconds * 5 )); then
            kill -TERM "$pid" 2>/dev/null || true
            sleep 0.2
            kill -KILL "$pid" 2>/dev/null || true
            { wait "$pid"; } 2>/dev/null || true
            return 124
        fi
        sleep 0.2
        ticks=$((ticks + 1))
    done

    wait "$pid"
}

media_probe_timeout_seconds() {
    local value="${MEDIA_PROBE_TIMEOUT_SECONDS:-10}"
    [[ "$value" =~ ^[0-9]+$ ]] && (( value > 0 )) || value=10
    printf '%s\n' "$value"
}

# Prints one of: missing_mount, unresponsive, missing_subdirs,
# local_path_missing, or an empty line when the media path is ready.
#
# Network paths are probed with a time-limited stat(2) rather than a directory
# listing: background launchd jobs are usually not granted the macOS
# "Network Volumes" privacy permission, which blocks readdir but not stat, and a
# plain [[ -d ]] on a dead SMB mount can block for hours.
media_mount_reason() {
    local project_dir="${1:-}"
    local media_dir required_dir probe_timeout rc

    media_dir="$(resolve_media_dir "$project_dir")"

    if ! media_dir_requires_mount "$project_dir"; then
        if [[ ! -d "$media_dir" ]]; then
            printf 'local_path_missing\n'
            return 0
        fi
        for required_dir in "$media_dir/Downloads" "$media_dir/Movies" "$media_dir/TV Shows"; do
            if [[ ! -d "$required_dir" ]]; then
                printf 'missing_subdirs\n'
                return 0
            fi
        done
        printf '\n'
        return 0
    fi

    if ! mount | grep -F " on $media_dir (" >/dev/null 2>&1; then
        printf 'missing_mount\n'
        return 0
    fi

    probe_timeout="$(media_probe_timeout_seconds)"
    for required_dir in "$media_dir/Downloads" "$media_dir/Movies" "$media_dir/TV Shows"; do
        rc=0
        run_with_timeout "$probe_timeout" /dev/null /bin/test -d "$required_dir" || rc=$?
        if (( rc == 124 )); then
            printf 'unresponsive\n'
            return 0
        fi
        if (( rc != 0 )); then
            printf 'missing_subdirs\n'
            return 0
        fi
    done

    printf '\n'
}

media_mount_ready() {
    local project_dir="${1:-}"
    [[ -z "$(media_mount_reason "$project_dir")" ]]
}

# Host part of MEDIA_SHARE_URL, e.g. smb://user@nas.local/media -> nas.local
media_share_host() {
    local share_url="$1" rest
    rest="${share_url#*://}"
    rest="${rest%%/*}"
    rest="${rest##*@}"
    rest="${rest%%:*}"
    printf '%s\n' "$rest"
}

# Checks the share's server answers on the SMB port. On failure sets
# MEDIA_SHARE_HOST_ERROR to a human-readable reason.
media_share_host_reachable() {
    local host="$1" lookup_file ip

    MEDIA_SHARE_HOST_ERROR=""
    if [[ -z "$host" ]]; then
        MEDIA_SHARE_HOST_ERROR="MEDIA_SHARE_URL has no host"
        return 1
    fi

    ip="$host"
    if [[ ! "$host" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        lookup_file="$(mktemp -t media-host-lookup)"
        run_with_timeout 5 "$lookup_file" /usr/bin/dscacheutil -q host -a name "$host" || true
        ip="$(awk '/^ip_address:/ {print $2; exit}' "$lookup_file")"
        rm -f "$lookup_file"
        if [[ -z "$ip" ]]; then
            MEDIA_SHARE_HOST_ERROR="cannot resolve $host"
            return 1
        fi
    fi

    if ! run_with_timeout 5 /dev/null /usr/bin/nc -z -G 3 "$ip" 445; then
        MEDIA_SHARE_HOST_ERROR="$host ($ip) is not answering on SMB port 445"
        return 1
    fi

    return 0
}

# Waits up to SECONDS for the share's server to become reachable.
wait_for_media_share_host() {
    local project_dir="${1:-}"
    local wait_seconds="${2:-0}"
    local host deadline

    host="$(media_share_host "$(resolve_media_share_url "$project_dir")")"
    deadline=$((SECONDS + wait_seconds))
    while ! media_share_host_reachable "$host"; do
        if (( SECONDS >= deadline )); then
            return 1
        fi
        sleep 10
    done
    return 0
}

# smbfs mount points of the share's server, excluding MEDIA_DIR itself.
media_share_other_mounts() {
    local host="$1" media_dir="$2"
    mount | grep -iF "@$host/" | grep -vF " on $media_dir (" \
        | sed -n 's/^.* on \(.*\) (smbfs.*$/\1/p' | tr '\n' ' '
}

# Mounts MEDIA_SHARE_URL without Finder, using credentials saved in the login
# Keychain. If an empty mount-point folder was left behind at MEDIA_DIR (macOS
# would otherwise mount at "<name>-1"), mount_smbfs mounts onto it directly;
# otherwise `mount volume` creates the mount point the same way Finder does.
# Usage: mount_media_share PROJECT_DIR [READY_WAIT] [HOST_WAIT]
#   READY_WAIT: seconds to wait for MEDIA_DIR to become ready after mounting
#   HOST_WAIT:  seconds to wait for the server to come back (e.g. router reboot)
# Returns 0 when ready, 1 when a mount was attempted and failed, 2 when no mount
# was attempted (not configured, server unreachable, or path in another state).
# On failure MEDIA_MOUNT_ERROR describes why.
mount_media_share() {
    local project_dir="${1:-}"
    local wait_seconds="${2:-30}"
    local host_wait_seconds="${3:-0}"
    local media_dir share_url host reason err_file rc deadline other_mounts method

    MEDIA_MOUNT_ERROR=""
    media_dir="$(resolve_media_dir "$project_dir")"
    share_url="$(resolve_media_share_url "$project_dir")"

    if ! media_dir_requires_mount "$project_dir"; then
        MEDIA_MOUNT_ERROR="MEDIA_DIR is not under /Volumes"
        return 2
    fi

    if [[ -z "$share_url" ]]; then
        MEDIA_MOUNT_ERROR="MEDIA_SHARE_URL is not configured"
        return 2
    fi

    reason="$(media_mount_reason "$project_dir")"
    if [[ -z "$reason" ]]; then
        return 0
    fi
    if [[ "$reason" != "missing_mount" ]]; then
        MEDIA_MOUNT_ERROR="media path is $reason, not unmounted"
        return 2
    fi

    host="$(media_share_host "$share_url")"
    other_mounts="$(media_share_other_mounts "$host" "$media_dir")"
    if [[ -n "$other_mounts" ]]; then
        MEDIA_MOUNT_ERROR="share is already mounted at ${other_mounts% } instead of $media_dir; eject it in Finder so it can be remounted"
        return 2
    fi

    if ! wait_for_media_share_host "$project_dir" "$host_wait_seconds"; then
        MEDIA_MOUNT_ERROR="$MEDIA_SHARE_HOST_ERROR (waited ${host_wait_seconds}s)"
        return 2
    fi

    err_file="$(mktemp -t media-mount)"
    rc=0
    if [[ -d "$media_dir" && -O "$media_dir" && "$share_url" == smb://* ]]; then
        method="mount_smbfs onto existing $media_dir"
        run_with_timeout 90 "$err_file" /sbin/mount_smbfs -N "//${share_url#smb://}" "$media_dir" || rc=$?
    else
        method="mount volume"
        # The URL is passed as an argument, not spliced into the script source.
        run_with_timeout 90 "$err_file" /usr/bin/osascript \
            -e 'on run argv' \
            -e 'mount volume (item 1 of argv)' \
            -e 'end run' \
            "$share_url" || rc=$?
    fi

    if (( rc != 0 )); then
        if (( rc == 124 )); then
            MEDIA_MOUNT_ERROR="$method timed out after 90s"
        else
            MEDIA_MOUNT_ERROR="$method failed (exit $rc): $(tr '\n' ' ' < "$err_file")"
        fi
        rm -f "$err_file"
        return 1
    fi
    rm -f "$err_file"

    deadline=$((SECONDS + wait_seconds))
    while (( SECONDS < deadline )); do
        if media_mount_ready "$project_dir"; then
            return 0
        fi
        sleep 1
    done

    if media_mount_ready "$project_dir"; then
        return 0
    fi

    reason="$(media_mount_reason "$project_dir")"
    other_mounts="$(media_share_other_mounts "$host" "$media_dir")"
    MEDIA_MOUNT_ERROR="$method succeeded but $media_dir is ${reason:-not ready}"
    if [[ -n "$other_mounts" ]]; then
        MEDIA_MOUNT_ERROR="$MEDIA_MOUNT_ERROR; share landed at ${other_mounts% }"
    fi
    return 1
}

mount_dependent_services() {
    local project_dir="${1:-}"
    local media_server

    media_server="$(get_env_value_from_project "MEDIA_SERVER" "$project_dir")"
    media_server="${media_server:-plex}"

    printf 'qbittorrent sonarr radarr bazarr'
    if [[ "$media_server" == "jellyfin" ]]; then
        printf ' jellyfin'
    fi
    printf '\n'
}

mount_independent_services() {
    printf 'gluetun prowlarr seerr flaresolverr\n'
}
