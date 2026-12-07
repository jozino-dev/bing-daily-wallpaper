# Bing Daily Wallpaper

Každý deň nastaví aktuálny obrázok z [Microsoft Bing](https://www.bing.com) ako tapetu pracovnej plochy.
Funguje na **Windows 10/11** aj **macOS** a nepotrebuje administrátorské práva.

- uprednostňuje rozlíšenie **UHD (3840 × 2160)**, a keď nie je k dispozícii, použije **Full HD**,
- obrázky si ukladá do lokálnej cache, takže rovnaký obrázok sa nesťahuje znova,
- všetko zapisuje do logu (`wallpaper.log`),
- beží na pozadí, bez okien a bez zásahu používateľa.

---

## Obsah

- [Inštalácia – Windows](#inštalácia--windows)
- [Inštalácia – macOS](#inštalácia--macos)
- [Nastavenia](#nastavenia)
- [Odinštalovanie](#odinštalovanie)
- [Riešenie problémov](#riešenie-problémov)
- [Štruktúra repozitára](#štruktúra-repozitára)
- [Licencia](#licencia)

---

## Inštalácia – Windows

**1. Stiahni projekt**

**[⬇ Download ZIP](https://github.com/jozino-dev/bing-daily-wallpaper/archive/refs/heads/main.zip)**

Stiahnutý súbor `bing-daily-wallpaper-main.zip` rozbaľ: klikni naň pravým tlačidlom a vyber **Extrahovať všetko…**.
Inštalátor nespúšťaj priamo z otvoreného ZIPu, nenašiel by ostatné súbory.

**2. Spusti inštalátor**

Otvor v rozbalenom priečinku podpriečinok `windows` a **dvakrát klikni na `install.cmd`**.

Otvorí sa čierne okno s priebehom inštalácie. Keď sa v ňom objaví `Done.`, stlač ľubovoľný kláves a okno sa zavrie. Tapeta sa do niekoľkých sekúnd zmení.

> **Ak sa objaví modré okno „Systém Windows ochránil váš počítač“**, klikni na **Ďalšie informácie → Spustiť aj tak**.
> Windows takto upozorňuje na každý súbor stiahnutý z internetu.

Inštalátor urobí tieto kroky:

- skopíruje skripty aj odinštalátor do `%LOCALAPPDATA%\BingWallpaper`,
- vytvorí v Plánovači úloh úlohu **BingDailyWallpaper** pre aktuálne prihláseného používateľa,
- tapetu hneď nastaví.

Rozbalený ZIP potom môžeš zmazať. Odinštalátor `uninstall.cmd` zostane v `%LOCALAPPDATA%\BingWallpaper` a inštalátor ti na konci vypíše presnú cestu.

**Kedy sa tapeta aktualizuje:** pri prihlásení (po 10 sekundách) a pri každom odomknutí počítača.

---

## Inštalácia – macOS

**1. Stiahni projekt**

**[⬇ Download ZIP](https://github.com/jozino-dev/bing-daily-wallpaper/archive/refs/heads/main.zip)**

Safari ZIP zvyčajne rozbalí automaticky v priečinku *Downloads*. Ak nie, dvakrát naň klikni.

**2. Spusti inštalátor v Termináli**

```bash
cd ~/Downloads/bing-daily-wallpaper-main/macos
bash install.sh
```

Inštalátor urobí tieto kroky:

- skopíruje skript aj odinštalátor do `~/Library/Application Support/BingWallpaper`,
- vytvorí LaunchAgent `local.bing.dailywallpaper`,
- tapetu hneď nastaví.

Rozbalený ZIP potom môžeš zmazať. Inštalátor ti na konci vypíše príkaz na odinštalovanie.

**3. Povoľ prístup**

Pri prvom spustení sa macOS opýta, či môže Terminál alebo `bash` ovládať **System Events**. Klikni na **Povoliť**.
Ak si to omylom zamietol, povolenie zapneš v *Nastavenia systému → Súkromie a bezpečnosť → Automatizácia*.

> Skript nepotrebuje inštalovať nič ďalšie (ani *Command Line Developer Tools*), používa iba nástroje, ktoré sú v macOS.

**Kedy sa tapeta aktualizuje:** pri prihlásení a každý deň o 9:05. Ak Mac o 9:05 spí (napríklad má zatvorené veko), tapeta sa zmení hneď po jeho prebudení. Ak ešte nie je pripojený na internet, skript čaká až 10 minút. Ak sa to ani tak nepodarí, Mac to po 9:05 skúša znova približne každú hodinu, kým dnešnú tapetu nenastaví.

> Otvorenie veka a zadanie hesla nie je pre macOS prihlásenie, ale odomknutie. Pri odomknutí sa tapeta samostatne neaktualizuje, ale prvé prebudenie po 9:05 to pokryje.

---

## Nastavenia

Nastavenia sú na začiatku hlavného skriptu. Po zmene v nainštalovanej kópii netreba nič reštartovať, prejaví sa pri ďalšom spustení.

| Nastavenie | Windows (`Set-BingWallpaper.ps1`) | macOS (`Set-BingWallpaper.sh`) | Predvolené |
|---|---|---|---|
| Región Bingu | `$Market` | `MARKET` | `sk-SK` |
| Tapeta pracovnej plochy | `$SetDesktopWallpaper` | vždy zapnuté | zapnuté |
| Uzamknutá obrazovka | `$SetLockScreenWallpaper` | nie je podporované | zapnuté |

Iné regióny: `cs-CZ`, `de-DE`, `en-GB`, `en-US`, `ja-JP`. Každý región môže mať v daný deň iný obrázok.

**Umiestnenie nainštalovaných súborov:**

| | Windows | macOS |
|---|---|---|
| Skripty a log | `%LOCALAPPDATA%\BingWallpaper` | `~/Library/Application Support/BingWallpaper` |
| Obrázky | `...\BingWallpaper\daily` | `.../BingWallpaper/daily` |

---

## Odinštalovanie

**Windows** – dvakrát klikni na **`uninstall.cmd`** v priečinku `%LOCALAPPDATA%\BingWallpaper` (do Prieskumníka ho môžeš vložiť do adresného riadka). Ak máš ešte rozbalený ZIP, funguje aj `uninstall.cmd` v jeho priečinku `windows`.

**macOS** – v Termináli spusti:

```bash
bash "$HOME/Library/Application Support/BingWallpaper/uninstall.sh"
```

Ak máš ešte rozbalený ZIP, funguje aj `bash uninstall.sh` v jeho priečinku `macos`.

Odinštalovanie odstráni plánovanú úlohu alebo LaunchAgent, skripty aj logy. Aktuálna tapeta zostane nastavená.
Stiahnuté obrázky v priečinku `daily` sa ponechajú. Ak ich chceš zmazať tiež, spusti v termináli `uninstall.cmd -RemoveImages` (Windows) alebo `uninstall.sh --remove-images` (macOS).

---

## Riešenie problémov

Ako prvé sa pozri do logu:

```powershell
# Windows
Get-Content "$env:LOCALAPPDATA\BingWallpaper\wallpaper.log" -Tail 20
```

```bash
# macOS
tail -n 20 "$HOME/Library/Application Support/BingWallpaper/wallpaper.log"
```

| Hláška v logu | Čo znamená |
|---|---|
| `Starting Bing wallpaper update (v1.4)` | Začiatok behu a nainštalovaná verzia. `(vunknown)` znamená verziu staršiu ako 1.4. |
| `Using cached UHD: ...` | Všetko v poriadku, dnešný obrázok už bol stiahnutý. |
| `Bing API unavailable (network not ready?), retrying…` | macOS: hneď po prebudení ešte nebola sieť, skript to skúša znova až 10 minút. Ak nasleduje `Bing API reachable`, je všetko v poriadku. |
| `Catch-up: today's wallpaper not set yet` | macOS: ranný beh dnes nevyšiel, hodinová kontrola to skúša znova. Ak nasleduje `Catch-up: Bing API unavailable`, ďalší pokus príde asi o hodinu. |
| `The remote name could not be resolved` / `Bing API unavailable after N attempts` | Pri spustení nebolo pripojenie na internet. Opraví sa to pri ďalšom spustení (na macOS najneskôr pri hodinovej kontrole). |
| `Lock Screen skipped: blocked by Windows policy.` | Uzamknutú obrazovku nastavuje správca (bežné na firemných PC). Tapeta pracovnej plochy funguje normálne. |
| `Could not set wallpaper (check Automation permission)` | macOS: povoľ Automatizáciu (pozri inštaláciu, krok 3). |

**Ktorú verziu mám nainštalovanú:**

```powershell
# Windows
Get-Content "$env:LOCALAPPDATA\BingWallpaper\VERSION"
```

```bash
# macOS
cat "$HOME/Library/Application Support/BingWallpaper/VERSION"
```

Ak súbor neexistuje, je nainštalovaná verzia staršia ako 1.4. Na aktualizáciu stačí stiahnuť nový ZIP a spustiť inštalátor znova. Stiahnuté obrázky aj log zostanú. Úpravy priamo v nainštalovanom skripte (napr. `$Market`) sa však prepíšu.

**Ručné spustenie na otestovanie:**

```powershell
# Windows
Start-ScheduledTask -TaskName "BingDailyWallpaper"
```

```bash
# macOS
launchctl kickstart -k "gui/$(id -u)/local.bing.dailywallpaper"
```

> Obrázok z Bingu sa zvyčajne mení okolo polnoci až rána podľa regiónu. Ak sa ráno zobrazí včerajší, nový sa nastaví pri najbližšom odomknutí (Windows) alebo o 9:05 či pri najbližšom prebudení po 9:05 (macOS).

---

## Štruktúra repozitára

```text
bing-daily-wallpaper/
├── windows/
│   ├── Set-BingWallpaper.ps1              # hlavný skript
│   ├── Run-BingWallpaper.vbs              # skryté spustenie bez okna PowerShellu
│   ├── install.cmd                        # inštalácia dvojklikom
│   ├── BingWallpaper-Install-script.ps1   # samotný inštalátor (spúšťa ho install.cmd)
│   ├── uninstall.cmd                      # odinštalovanie dvojklikom
│   └── BingWallpaper-Uninstall-script.ps1 # samotný odinštalátor (spúšťa ho uninstall.cmd)
├── macos/
│   ├── Set-BingWallpaper.sh    # hlavný skript
│   ├── install.sh              # inštalácia LaunchAgenta
│   └── uninstall.sh
├── docs/
│   └── TECHNICAL.md            # technická dokumentácia pre vývoj
└── VERSION                     # číslo verzie, inštalátor ho kopíruje k skriptom
```

---

## Licencia

Kód je dostupný pod licenciou [MIT](LICENSE).

Obrázky sú vlastníctvom spoločnosti Microsoft a ich autorov. Skript ich sťahuje len na osobné použitie ako tapetu a nie sú súčasťou tohto repozitára.
Projekt nie je spojený so spoločnosťou Microsoft.
