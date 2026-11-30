# AmneziaWG 3.1 для Brightspeed XR1710G

Модуль ядра AmneziaWG и пакеты LuCI для **Gemtek XR1710G (UBI)** с OpenWrt SNAPSHOT, `airoha/an7581` и `aarch64_cortex-a53`. Обычный WireGuard остаётся установленным. VPN-подключение настраивается отдельно.

## Как выбрать пакеты

Подключитесь к роутеру по SSH и выполните:

```sh
ubus call system board
apk list -I kernel
```

Модель в `board_name` должна быть `gemtek,xr1710g-ubi`, а `target` — `airoha/an7581`. Найдите в [Releases](https://github.com/PoTuStoronu222/awg-openwrt/releases) четыре APK для своего ABI. Номер ядра и полный хеш должны совпадать с установленным пакетом `kernel`.

Например, для установленного ядра:

```text
kernel-6.18.64~847be07f7118749047ebf860a0b05de6-r1
```

в именах APK должен быть указан ABI:

```text
6.18.64-1-847be07f7118749047ebf860a0b05de6
```

У всех четырёх файлов должны также совпадать ревизия сборки, `aarch64_cortex-a53` и `airoha_an7581`. Нужны `kmod-amneziawg`, `amneziawg-tools`, `luci-proto-amneziawg` и `luci-i18n-amneziawg-ru`.

## Установка для ядра 6.18.64

Только для ABI **`6.18.64-1-847be07f7118749047ebf860a0b05de6`** запустите на роутере:

```sh
wget -O /tmp/install-xr1710g-awg.sh https://raw.githubusercontent.com/PoTuStoronu222/awg-openwrt/4e2156c3328717ab92e4b6a99e44550cc640f6ce/install-xr1710g-amneziawg.sh && echo '38d90d9a8700bd0086dc2616319ce15250674098f4c201d553dd0025fd6401b9  /tmp/install-xr1710g-awg.sh' | sha256sum -c && sh /tmp/install-xr1710g-awg.sh
```

Установщик проверяет модель, платформу, ABI и контрольные суммы APK. После установки загружает модуль. Для другого ABI эта команда остановится; используйте соответствующие APK из Releases.

## Установка для другого ABI

1. В [Releases](https://github.com/PoTuStoronu222/awg-openwrt/releases) найдите комплект из четырёх APK с ABI вашего ядра. Если такого комплекта нет, не устанавливайте пакет для другого ядра.
2. Скопируйте четыре файла на роутер, например в `/tmp/xr1710g-awg/`. Их можно скачать на роутер по ссылкам из Releases или передать с компьютера. Сохраняйте файлы только выбранного комплекта в этой папке.
3. Убедитесь, что имена всех четырёх файлов содержат нужный ABI, и установите их:

```sh
cd /tmp/xr1710g-awg || exit
ls -1 *.apk
apk update
apk add --allow-untrusted ./*.apk
modprobe amneziawg
```

`--allow-untrusted` разрешает установку локальных APK без доверенной подписи. Проверка зависимостей ядра при этом остаётся включённой. Для установки требуются доступные репозитории OpenWrt с подходящими зависимостями. Если роутер не открывает GitHub, скачайте файлы на компьютер и передайте на роутер.

## Проверка после установки

```sh
lsmod | grep '^amneziawg'
awg --version
cat /etc/modules.d/90-amneziawg
```

После перезагрузки снова выполните `lsmod | grep '^amneziawg'`: строка `amneziawg` означает, что модуль загрузился. Наличие модуля само по себе не означает, что VPN-туннель настроен или подключён.

## Автоматические сборки

[GitHub Actions](https://github.com/PoTuStoronu222/awg-openwrt/actions/workflows/build-snapshot.yml) ежедневно проверяет официальный OpenWrt SNAPSHOT для `airoha/an7581`. При появлении новой версии он использует доступный SDK, проверяет архитектуру и зависимость модуля от точного ABI ядра, после чего публикует четыре APK в отдельном prerelease. Прежние релизы и пакеты сохраняются.

Повторную сборку можно запустить вручную: **Actions → XR1710G - Build AmneziaWG for OpenWrt Snapshot → Run workflow**. В `expected_abi` можно указать ABI своего ядра: при несовпадении с текущим SDK сборка остановится. Если оставить поле пустым, будет использован ABI текущего официального SNAPSHOT. `force_rebuild` заменяет одноимённые APK текущей версии; без необходимости его не включайте.

GitHub не видит прошивку на роутере и не устанавливает обновления автоматически. Для пользовательской прошивки или старого SNAPSHOT текущий официальный SDK может не подойти либо уже быть недоступен. Готовые APK используйте только при точном совпадении ABI; не подменяйте ABI и не отключайте проверку зависимости ядра.

Пакеты собраны в этом форке на основе [2Grey/awg-openwrt](https://github.com/2Grey/awg-openwrt) и исходников [AmneziaWG](https://github.com/amnezia-vpn). Это не официальный пакет OpenWrt или Amnezia.
