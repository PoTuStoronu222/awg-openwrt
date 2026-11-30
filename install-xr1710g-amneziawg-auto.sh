#!/bin/sh
# Install matching XR1710G AmneziaWG release APKs, or verify with --check.
set -eu

fail() { echo "Ошибка: $*" >&2; exit 1; }
mode=${1:-install}
case "$mode" in install|--check) ;; *) fail 'используйте установщик без параметров или с --check' ;; esac
[ "$(id -u)" = 0 ] || fail 'запустите установщик от root'
for cmd in ubus jsonfilter apk wget sha256sum mktemp awk; do
    command -v "$cmd" >/dev/null 2>&1 || fail "не найдена команда $cmd"
done
board=$(ubus call system board) || fail 'не удалось определить устройство'
[ "$(printf '%s' "$board" | jsonfilter -e '@.board_name')" = 'gemtek,xr1710g-ubi' ] || fail 'требуется Gemtek XR1710G (UBI)'
[ "$(printf '%s' "$board" | jsonfilter -e '@.release.target')" = 'airoha/an7581' ] || fail 'требуется платформа airoha/an7581'

kernel_line=$(apk list -I kernel | awk '$1 ~ /^kernel-/ {print $1 " " $2}')
[ "$(printf '%s\n' "$kernel_line" | wc -l)" -eq 1 ] || fail 'не удалось однозначно определить ядро'
kernel=${kernel_line%% *}; arch=${kernel_line#* }
[ "$arch" = aarch64_cortex-a53 ] || fail "неподдерживаемая архитектура: $arch"
kernel=${kernel#kernel-}
version=${kernel%%~*}; rest=${kernel#*~}; hash=${rest%-r*}; release=${rest##*-r}
case "$version" in ''|*[!0-9.]* ) fail 'неизвестный формат версии ядра' ;; esac
case "$release" in ''|*[!0-9]* ) fail 'неизвестный формат версии пакета ядра' ;; esac
case "$hash" in ''|*[!0-9a-f]* ) fail 'неизвестный формат ABI ядра' ;; esac
[ "${#hash}" -eq 32 ] && [ "$kernel" = "$version~$hash-r$release" ] || fail 'неизвестный формат ABI ядра'
abi="$version-$release-$hash"
echo "XR1710G: ABI ядра $abi"

tmp=$(mktemp -d /tmp/xr1710g-awg.XXXXXX) || fail 'не удалось создать временную папку'
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
packages='kmod-amneziawg amneziawg-tools luci-proto-amneziawg luci-i18n-amneziawg-ru'
index='https://raw.githubusercontent.com/PoTuStoronu222/awg-openwrt/xr1710g-release-index/xr1710g-release-index.txt'
base='https://github.com/PoTuStoronu222/awg-openwrt/releases/download'
wget -q -T 30 -O "$tmp/index" "$index" || fail 'не удалось скачать список релизов; проверьте соединение с GitHub'
found=0
for tag in $(awk '!seen[$1]++ {print $1}' "$tmp/index"); do
    case "$tag" in snapshot-*) ;; *) continue ;; esac
    case "$tag" in *[!a-zA-Z0-9._-]*|'') continue ;; esac
    : > "$tmp/checksums"
    complete=1
    for package in $packages; do
        filename="${package}_${tag}_${abi}_${arch}_airoha_an7581.apk"
        checksum=$(awk -v t="$tag" -v f="$filename" '$1 == t && $3 == f {print $2}' "$tmp/index")
        case "$checksum" in *[!0-9a-f]*|'') complete=0; break ;; esac
        [ "${#checksum}" -eq 64 ] || { complete=0; break; }
        printf '%s  %s\n' "$checksum" "$filename" >> "$tmp/checksums"
    done
    if [ "$complete" = 1 ]; then found=1; break; fi
done
[ "$found" = 1 ] || fail "комплект APK для ABI $abi не найден в релизах"
echo "Найден релиз $tag; скачиваем и проверяем четыре пакета"
cd "$tmp"
for package in $packages; do
    filename="${package}_${tag}_${abi}_${arch}_airoha_an7581.apk"
    # The first XR1710G release also has pinned raw GitHub copies, useful when
    # github.com release downloads are blocked but raw.githubusercontent.com works.
    rawfile=''
    if [ "$tag" = snapshot-r38634-899e928421 ] && [ "$abi" = 6.18.64-1-847be07f7118749047ebf860a0b05de6 ]; then
        case "$package" in
            kmod-amneziawg) rawfile=XR1710G-kmod-amneziawg-autoload-r2.apk ;;
            *) rawfile="$package.apk" ;;
        esac
    fi
    if [ -n "$rawfile" ]; then
        raw="https://raw.githubusercontent.com/PoTuStoronu222/awg-openwrt/4e2156c3328717ab92e4b6a99e44550cc640f6ce/$rawfile"
        expected=$(awk -v f="$filename" '$2 == f {print $1}' checksums)
        if wget -q -T 20 -O "$filename" "$raw" && [ "$(sha256sum "$filename" | awk '{print $1}')" = "$expected" ]; then
            continue
        fi
    fi
    wget -q -T 20 -O "$filename" "$base/$tag/$filename" || fail "не удалось скачать $filename"
done
sha256sum -c checksums || fail 'контрольная сумма APK не совпала'
if [ "$mode" = --check ]; then echo 'Проверка завершена: все четыре APK подходят по имени и контрольной сумме.'; exit 0; fi
echo 'Обновляем списки пакетов и устанавливаем AmneziaWG'
apk update || fail 'не удалось обновить списки пакетов OpenWrt'
apk add --allow-untrusted ./kmod-amneziawg_*.apk ./amneziawg-tools_*.apk ./luci-proto-amneziawg_*.apk ./luci-i18n-amneziawg-ru_*.apk || fail 'установка не удалась; проверьте зависимости и ABI ядра'
modprobe amneziawg || fail 'пакеты установлены, но модуль не загрузился; проверьте logread'
echo 'AmneziaWG установлен и модуль загружен.'
awg --version
