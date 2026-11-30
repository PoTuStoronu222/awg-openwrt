#!/bin/sh
set -eu

revision='r38634-899e928421'
kernel='6.18.64~847be07f7118749047ebf860a0b05de6-r1'
base='https://raw.githubusercontent.com/PoTuStoronu222/awg-openwrt/xr1710g-apk-download'
board="$(ubus call system board)"
[ "$(printf '%s' "$board" | jsonfilter -e '@.board_name')" = 'gemtek,xr1710g-ubi' ] || { echo 'Ошибка: требуется Gemtek XR1710G (UBI).' >&2; exit 1; }
[ "$(printf '%s' "$board" | jsonfilter -e '@.release.target')" = 'airoha/an7581' ] || { echo 'Ошибка: неверная платформа OpenWrt.' >&2; exit 1; }
[ "$(printf '%s' "$board" | jsonfilter -e '@.release.revision')" = "$revision" ] || { echo 'Ошибка: нужна OpenWrt SNAPSHOT r38634-899e928421.' >&2; exit 1; }
apk list -I kernel | grep -F "kernel-$kernel " >/dev/null || { echo 'Ошибка: ABI ядра не совпадает.' >&2; exit 1; }

dir="$(mktemp -d /tmp/xr1710g-awg.XXXXXX)"
trap 'rm -rf "$dir"' EXIT HUP INT TERM
cd "$dir"
for name in kmod-amneziawg amneziawg-tools luci-proto-amneziawg luci-i18n-amneziawg-ru; do
  echo "Загрузка $name..."
  wget -T 30 -O "$name.apk" "$base/$name.apk"
done
sha256sum -c <<'CHECKSUMS'
d036bbfb6470f6adda0ddead766f1c207baa7370a087b7a8f654956abe578f3a  kmod-amneziawg.apk
c0acb399ca6432f8ff304e1e37eebc4298a4ad947962b26ff2ae6210dda7f8ac  amneziawg-tools.apk
93a2010e13c1cbc124ff431bbb1460ad02456c682d5221263abcdd5df0bfbfc7  luci-proto-amneziawg.apk
f830b453eac8457b3f70eb935f4115b01dc24e439f998e600d444de0154c425c  luci-i18n-amneziawg-ru.apk
CHECKSUMS
echo 'Установка проверенных APK...'
apk add --allow-untrusted ./kmod-amneziawg.apk ./amneziawg-tools.apk ./luci-proto-amneziawg.apk ./luci-i18n-amneziawg-ru.apk
echo 'Проверка модуля...'
modprobe amneziawg
lsmod | grep '^amneziawg'
awg --version
echo 'Установка завершена. Автозагрузка появится после установки пакета ядра.'
