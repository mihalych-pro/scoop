# Бакет Scoop от mihalych-pro

[English](README.md) · **Русский**

Пакеты для Windows, которые можно установить с помощью [Scoop](https://scoop.sh).

В **[APPS.md](APPS.md)** перечислены доступные в этом бакете приложения,
поддерживаемые архитектуры, текущие версии и даты обновления.

## Установка

Один раз добавьте бакет в PowerShell, затем установите нужный пакет из
[каталога](APPS.md). В этом примере устанавливается и запускается терминальный редактор.

```powershell
scoop bucket add mihalych-pro https://github.com/mihalych-pro/scoop
scoop install mihalych-pro/kubesmith
kubesmith
```

Пакет `deckhouse-cli` устанавливает команду `d8`. Чтобы узнать версию встроенного
kubectl без подключения к кластеру, выполните `d8 k version --client`.
Для проверки локального модуля Deckhouse выполните `dmt lint .\my-module`.

Чтобы посмотреть параметры генератора, выполните `onion-gen --help`.
Чтобы запустить графический редактор, выполните `kubesmith-gui` или выберите
**Kubesmith** в меню «Пуск».

Оба пакета Kubesmith можно установить одновременно. Для графической версии
нужны Windows 10 версии 1803 или новее и [WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/).

Чтобы обновить бакет и установленный пакет, выполните следующие команды.

```powershell
scoop update
scoop update kubesmith
```

## Автоматические обновления

[Update manifests](https://github.com/mihalych-pro/scoop/actions/workflows/bump-manifests.yml)
запускается каждые шесть часов, в 00:17, 06:17, 12:17 и 18:17 по UTC. Процесс проверяет
стабильные релизы, соответствие манифестов схеме и контрольные суммы SHA-256
всех загружаемых файлов для Windows. Для каждого пакета создаётся отдельный
пул-реквест (PR) с манифестом и обновлённым `APPS.md`. При ручном запуске
в ветке `main` укажите имена пакетов через пробел или оставьте поле пустым,
чтобы проверить все пакеты.

[Merge automated bumps](https://github.com/mihalych-pro/scoop/actions/workflows/merge-automated-prs.yml)
запускается каждые шесть часов, в 00:33, 06:33, 12:33 и 18:33 по UTC. Даже при ручном
запуске с момента создания PR и с момента последнего коммита должно пройти
не менее 24 часов. Задание заново формирует манифест и каталог на основе
`main` и выполняет слияние методом squash только для проверенного коммита.
Поскольку слияние меняет общий каталог, задание запрашивает обновление
оставшихся веток. Каждый новый коммит запускает отсчёт заново.

[Refresh application catalog](https://github.com/mihalych-pro/scoop/actions/workflows/update-apps.yml)
позволяет вручную восстановить каталог. PR на проверку создаётся только
в том случае, если содержимое `APPS.md` расходится с текущими манифестами.
Если PR меняет только каталог, выполните слияние вручную.

Чтобы приостановить обновление пакета, снимите метку `automated-bump` или
переведите PR в черновик. Все процессы используют встроенный `GITHUB_TOKEN`.
В настройках репозитория включите **Allow GitHub Actions to create and approve
pull requests** и **Allow squash merging**.

## Локальные проверки

Структура репозитория соответствует [шаблону бакета Scoop](https://github.com/ScoopInstaller/BucketTemplate).
Актуальные [манифесты](https://github.com/ScoopInstaller/Scoop/wiki/App-Manifests)
находятся в `bucket/`. Установите Scoop и запускайте вспомогательные скрипты
PowerShell из корневого каталога репозитория.

```powershell
.\bin\checkver.ps1
.\bin\checkver.ps1 kubesmith -Update
.\bin\checkhashes.ps1 kubesmith
.\bin\formatjson.ps1 kubesmith
.\bin\generate-docs.ps1
```

С помощью Pester и BuildHelpers можно запустить те же проверки схемы
и форматирования, что и в CI.

```powershell
Install-Module -Name Pester, BuildHelpers -Scope CurrentUser -Force
.\bin\generate-docs.ps1 -Check
.\bin\test.ps1
```

Порядок сопровождения пакетов описан в [AGENTS.md](AGENTS.md).
