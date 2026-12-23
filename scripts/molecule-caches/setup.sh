#!/usr/bin/env bash
set -euo pipefail

if (( EUID != 0 )); then
    echo "Run this script as root." >&2
    exit 1
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
apt_cache_dir=/cache/apt-cacher-ng
apt_config_dir=/etc/apt-cacher-ng-ci
bottle_cache_dir=/cache/homebrew-bottles

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends apt-cacher-ng nginx

install -d -o apt-cacher-ng -g apt-cacher-ng "$apt_cache_dir"
install -d -m 0755 "$apt_config_dir"
install -m 0644 "$script_dir/apt-cacher-ng.conf" "$apt_config_dir/acng.conf"
apt-cacher-ng -c "$apt_config_dir"

install -d -o www-data -g www-data "$bottle_cache_dir"
install -m 0644 "$script_dir/homebrew-bottle-proxy.conf" /etc/nginx/conf.d/homebrew-bottle-proxy.conf
rm -f /etc/nginx/sites-enabled/default
nginx -t
nginx
