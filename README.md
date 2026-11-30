# AmneziaWG 3.1 для Brightspeed XR1710G

Пакеты AmneziaWG для **Gemtek XR1710G (UBI)** с OpenWrt на платформе `airoha/an7581`. Используется модуль ядра AmneziaWG, обычный WireGuard не заменяется.

## Установка одной командой

Подключитесь к роутеру по SSH и выполните:

```sh
wget -O /tmp/install-xr1710g-awg.sh https://raw.githubusercontent.com/PoTuStoronu222/awg-openwrt/4e2156c3328717ab92e4b6a99e44550cc640f6ce/install-xr1710g-amneziawg.sh && echo '38d90d9a8700bd0086dc2616319ce15250674098f4c201d553dd0025fd6401b9  /tmp/install-xr1710g-awg.sh' | sha256sum -c && sh /tmp/install-xr1710g-awg.sh
```

Установщик проверит модель, платформу и ABI ядра, скачает четыре APK с GitHub, проверит контрольные суммы и установит их. После установки загрузит модуль. В пакет модуля включена автозагрузка при старте OpenWrt. Команда не создаёт VPN-интерфейс и не настраивает маршруты.

Установщик рассчитан на модель `gemtek,xr1710g-ubi`, архитектуру `aarch64_cortex-a53`, пакетный менеджер APK и ядро с ABI **`6.18.64-1-847be07f7118749047ebf860a0b05de6`**. При несовпадении модели, платформы или ABI установка остановится. Ревизия OpenWrt может отличаться при совпадении ABI; для другого ABI нужна новая сборка.

Установщик проверен на синтаксис и в тестовой среде: проверки модели, ABI и контрольных сумм, включая отказ при повреждении пакета. Полный запуск на чистом роутере ещё не проверен. Для установки зависимостей нужны доступные настроенные репозитории OpenWrt. Параметр `--allow-untrusted` разрешает установку локальных APK без доверенной подписи; проверка зависимости ядра остаётся включённой.

## Проверка после установки

```sh
lsmod | grep '^amneziawg'
awg --version
cat /etc/modules.d/90-amneziawg
```

После перезагрузки снова выполните `lsmod | grep '^amneziawg'`: наличие строки `amneziawg` подтверждает автозагрузку. VPN-соединение настраивается отдельно.

## Пакеты и сборка

- `kmod-amneziawg` — модуль ядра с автозагрузкой.
- `amneziawg-tools` — утилита `awg`.
- `luci-proto-amneziawg` — поддержка протокола в LuCI.
- `luci-i18n-amneziawg-ru` — русская локализация.

[Релиз для OpenWrt SNAPSHOT r38634-899e928421](https://github.com/PoTuStoronu222/awg-openwrt/releases/tag/snapshot-r38634-899e928421) · [Сборка для XR1710G в GitHub Actions](https://github.com/PoTuStoronu222/awg-openwrt/actions/workflows/build-snapshot.yml) · [Прямые файлы и установщик](https://github.com/PoTuStoronu222/awg-openwrt/tree/xr1710g-apk-download)

## Автоматические сборки для XR1710G

GitHub Actions ежедневно проверяет официальный OpenWrt SNAPSHOT для `airoha/an7581`. При появлении новой сборки он использует её SDK, проверяет зависимость APK от точного ABI ядра и публикует четыре пакета в отдельном prerelease. Уже опубликованные пакеты для прежних версий сохраняются.

Ручной запуск доступен во вкладке [Actions](https://github.com/PoTuStoronu222/awg-openwrt/actions/workflows/build-snapshot.yml): параметр `expected_abi` можно заполнить, чтобы сборка остановилась, если ABI текущего SDK не совпадает с указанным. `force_rebuild` заменяет одноимённые файлы только для выбранной текущей версии; обычно его включать не нужно.

Для другой прошивки перед установкой сравните её ABI (`apk list -I kernel`) с ABI в имени APK и используйте только совпадающий набор. Сборка работает с актуальным официальным SDK, а не с произвольной пользовательской прошивкой. GitHub не видит установленную на роутере прошивку и не устанавливает пакеты автоматически. Приведённая выше команда установщика пока рассчитана только на указанный в ней прежний ABI; новые пакеты доступны в [Releases](https://github.com/PoTuStoronu222/awg-openwrt/releases).

При смене ABI ядра требуется совместимый официальный OpenWrt SDK и новая сборка. Не подменяйте ABI и не отключайте проверку зависимостей ядра.

Пакеты собраны в этом форке на основе [2Grey/awg-openwrt](https://github.com/2Grey/awg-openwrt) и исходников проекта [AmneziaWG](https://github.com/amnezia-vpn). Это не официальный пакет OpenWrt или Amnezia.
