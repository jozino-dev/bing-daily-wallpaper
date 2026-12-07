# Bing Daily Wallpaper – technická dokumentácia

**Verzia dokumentácie:** 2.0
**Aktualizácia:** 7. 12. 2026
**Platformy:** Windows 10/11, macOS (manuálne overené na Tahoe 26.6)

Návod na inštaláciu pre používateľov je v [README](../README.md). Tento dokument je určený na ďalší vývoj.

## 1. Účel a vetvy projektu

Projekt automaticky získava aktuálny denný obrázok z Microsoft Bing pre zvolený región (predvolene `sk-SK`) a nastavuje ho ako tapetu pracovnej plochy. Má **dve samostatné implementácie** so spoločným zdrojom obrázkov:

- **Windows** (`windows/`): PowerShell (`Set-BingWallpaper.ps1`), skrytý spúšťač VBScript (`Run-BingWallpaper.vbs`), inštalátor `BingWallpaper-Install-script.ps1` a `BingWallpaper-Uninstall-script.ps1` (spúšťané dvojklikom cez `install.cmd` / `uninstall.cmd`), ktoré vytvárajú a odstraňujú úlohu v Plánovači úloh.
- **macOS** (`macos/`): Bash (`Set-BingWallpaper.sh`), JavaScript for Automation (`osascript -l JavaScript`) na čítanie JSON, `curl`, `sips`, AppleScript/System Events, inštalátor `install.sh` vytvárajúci LaunchAgent a `uninstall.sh`.

Vetvy sú nezávislé a zmeny treba vyhodnocovať pre každú platformu osobitne.

## 2. Spoločný tok spracovania

1. Získať JSON z `https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=<región>`.
2. Z odpovede vyčítať `startdate` a `urlbase` a z URL odvodiť identifikátor obrázka.
3. Najprv skúsiť UHD (`3840 × 2160`), potom záložný variant `1920 × 1080` (FHD).
4. Ak je obrázok už v priečinku `daily`, použiť ho. Inak ho stiahnuť a overiť rozlíšenie.
5. Nastaviť tapetu systémovým mechanizmom príslušnej platformy a zapísať výsledok do `wallpaper.log`.

Obrázky sú pomenované ako `YYYYMMDD_<ID>_UHD.jpg` alebo `YYYYMMDD_<ID>_FHD.jpg`, napríklad `20261025_OHR.MaligneFest_ROW1322674228_UHD.jpg`. Bing API je externá, nedokumentovaná závislosť a jeho správanie sa môže zmeniť.

### Verzie a aktualizácia

- Číslo verzie je jediný riadok v súbore `VERSION` v koreni repozitára (napr. `1.4`) a zodpovedá tagu `v<verzia>`.
- Inštalátor oboch platforiem ho skopíruje do nainštalovaného priečinka. Pred kopírovaním prečíta starý `VERSION` a vypíše `Installing …`, `Reinstalling …` alebo `Upgrading from X to Y`. Ak `VERSION` chýba, ale hlavný skript existuje, ide o inštaláciu verzie 1.3.1 alebo staršej.
- Hlavný skript pri každom behu zapíše verziu do logu: `Starting Bing wallpaper update (v1.4)`. Ak `VERSION` chýba, zapíše `vunknown`.
- Aktualizácia = opätovné spustenie inštalátora z nového ZIPu. Inštalátory prepíšu skripty a znova zaregistrujú úlohu alebo LaunchAgent, takže kontrola predchádzajúcej verzie nie je pre správny výsledok potrebná. Priečinok `daily` a `wallpaper.log` zostanú.
- Súbory z predchádzajúcich verzií, ktoré sa premenujú alebo zrušia, treba pridať do zoznamu `$Obsolete` (Windows) alebo `OBSOLETE` (macOS) v inštalátore. Inštalátor ich pri aktualizácii zmaže. Zoznamy sú zatiaľ prázdne.
- Inštalátor bez súboru `VERSION` skončí chybou, preto sa musí spúšťať z celého rozbaleného ZIPu.
- Automatická kontrola novej verzie na GitHube ani automatická aktualizácia sa zámerne nerobí (sieťová závislosť, zložitosť, bezpečnosť).

## 3. Windows vetva

### Inštalácia a umiestnenie

Používateľ dvakrát klikne na `install.cmd` v priečinku `windows`. Ten bez administrátorských práv spustí:

```powershell
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0BingWallpaper-Install-script.ps1"
```

PowerShell sa volá plnou cestou, aby inštalácia nezávisela od premennej `PATH`. Pri chybe vypíše hlásenie, okno nechá otvorené (`pause`) a vráti nenulový kód. `uninstall.cmd` funguje rovnako a parametre (napr. `-RemoveImages`) posúva ďalej do `BingWallpaper-Uninstall-script.ps1`.

Inštalátor urobí tieto kroky:

1. skopíruje `Set-BingWallpaper.ps1`, `Run-BingWallpaper.vbs`, `uninstall.cmd`, `BingWallpaper-Uninstall-script.ps1` a `VERSION` do `%LOCALAPPDATA%\BingWallpaper` a odstráni z nich značku „stiahnuté z internetu“ (`Unblock-File`),
2. zaregistruje úlohu **`BingDailyWallpaper`** pre aktuálneho používateľa (`WindowsIdentity.GetCurrent()`) s `LogonType Interactive` a `RunLevel Limited`,
3. úlohu hneď spustí.

Po inštalácii:

```text
%LOCALAPPDATA%\BingWallpaper\
  Set-BingWallpaper.ps1
  Run-BingWallpaper.vbs
  uninstall.cmd
  BingWallpaper-Uninstall-script.ps1
  VERSION
  wallpaper.log
  daily\
```

Žiadny používateľ, SID ani cesta nie sú v repozitári natvrdo zapísané. Úloha sa vytvára dynamicky pre toho, kto inštalátor spustí.

### Spúšťacie podmienky úlohy

- `AtLogOn` pre aktuálneho používateľa s oneskorením **10 sekúnd**,
- `MSFT_TaskSessionStateChangeTrigger` so `StateChange = 8` (**SessionUnlock**), vytvorený cez CIM, pretože `New-ScheduledTaskTrigger` odomknutie nepodporuje,
- akcia `wscript.exe "%LOCALAPPDATA%\BingWallpaper\Run-BingWallpaper.vbs"`,
- `MultipleInstances IgnoreNew`, beh aj na batériu, časový limit 10 minút.

**Samostatný 24-hodinový časovač úloha neobsahuje.**

`Run-BingWallpaper.vbs` spustí `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ...` skryto (`shell.Run ..., 0, False`). `-ExecutionPolicy Bypass` je potrebný, lebo na Windows klientoch je predvolená politika `Restricted`. Politiku nastavenú cez skupinovú politiku (GPO) tento parameter neprepíše.

### Tapeta a uzamknutá obrazovka

Na tapetu pracovnej plochy sa používa Windows API `SystemParametersInfo` / `SPI_SETDESKWALLPAPER` so štýlom *Fill* (`WallpaperStyle = 10`).

Uzamknutú obrazovku sa skript pokúša nastaviť cez WinRT `Windows.System.UserProfile.LockScreen`. Predtým kontroluje politiku `HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization` / `NoChangingLockScreen`. Na spravovaných (firemných) počítačoch je zmena zvyčajne zablokovaná a v logu sa objaví `Lock Screen skipped: blocked by Windows policy.` Úspešné nastavenie uzamknutej obrazovky nie je garantované.

### Validácia a cache

Rozmery sa overujú cez `System.Drawing`, aj pri súboroch, ktoré sú už v cache. UHD vyžaduje aspoň 3840 × 2160, FHD presne 1920 × 1080. Sťahuje sa do dočasného súboru `*.tmp`, ktorý sa na cieľové miesto presunie až po validácii.

### Odinštalovanie

`BingWallpaper-Uninstall-script.ps1` odstráni úlohu `BingDailyWallpaper`, skripty aj logy. Priečinok `daily` ponechá. Prepínač `-RemoveImages` odstráni celý `%LOCALAPPDATA%\BingWallpaper`.

`uninstall.cmd` sa dá spustiť aj z nainštalovaného priečinka, hoci pri tom zmaže sám seba. Celý skript je jeden blok `( ... )` a končí `(goto) 2>nul & exit /b <kód>`, takže `cmd.exe` súbor po zmazaní už nečíta (inak vypíše `The batch file cannot be found`). Pred spustením PowerShellu sa prepne do `%TEMP%` a PowerShell skript tiež, aby sa priečinok dal zmazať. Za úspech sa považuje iba návratový kód presne 0, lebo `powershell.exe` vie vrátiť aj záporný kód.

## 4. macOS vetva

### Inštalácia a umiestnenie

```bash
cd macos
bash install.sh
```

Inštalátor skopíruje hlavný skript aj odinštalátor do:

```text
~/Library/Application Support/BingWallpaper/
  Set-BingWallpaper.sh
  uninstall.sh
  VERSION
  last-update        # dátum posledného úspešného behu po 9:05 (od v1.5)
  wallpaper.log
  launchd.out.log
  launchd.err.log
  daily/
```

A vytvorí dva LaunchAgenty v `~/Library/LaunchAgents/`:

**`local.bing.dailywallpaper.plist`** (hlavný beh), spúšťa `Set-BingWallpaper.sh --after 09:05`:

- `RunAtLoad = true`: spustenie pri načítaní agenta, teda pri skutočnom prihlásení (po reštarte alebo odhlásení) a pri inštalácii,
- `StartCalendarInterval` s `Hour = 9`, `Minute = 5`: denne o 9:05 miestneho času, bez ohľadu na čas inštalácie,
- výstupy do `launchd.out.log` a `launchd.err.log`.

**`local.bing.dailywallpaper.catchup.plist`** (doplnková kontrola, od v1.5), spúšťa `Set-BingWallpaper.sh --catch-up --after 09:05`:

- `StartInterval = 3600`: približne každú hodinu, keď Mac nespí (čas spánku sa nezapočítava),
- `RunAtLoad` nie je nastavené.

Čas 9:05 je zapísaný na jednom mieste, v premenných `RUN_HOUR` a `RUN_MINUTE` v `install.sh`. Odtiaľ sa dostane do oboch agentov aj do argumentu `--after`.

Používa `launchctl bootout` (ak už registrácia existuje), `launchctl bootstrap` a pre hlavný beh `launchctl kickstart`.

**Doplnková kontrola (`--catch-up`):**

- Pred časom `--after` skončí hneď a nič nezapíše do logu. Bing mení obrázok ráno, takže skorší beh by mohol stiahnuť včerajší obrázok a označiť deň ako hotový.
- Ak súbor `last-update` obsahuje dnešný dátum, skončí hneď a nič nezapíše do logu. Na internet sa vtedy nepripája.
- Inak zapíše `Catch-up: today's wallpaper not set yet` a urobí jeden pokus bez čakania. Ak sieť nie je, zapíše `Catch-up: Bing API unavailable, next check in about an hour`.
- Do `last-update` sa zapisuje dnešný dátum po úspešnom nastavení tapety, ale iba ak beh (hlavný alebo doplnkový) prebehol po čase `--after`. Beh pri prihlásení pred 9:05 deň ako hotový neoznačí, takže beh o 9:05 aj kontrola zostanú aktívne.
- Súbežnému behu bráni zámok `.running` (priečinok). Kontrola pri aktívnom zámku skončí, hlavný beh pokračuje. Zámok starší ako 20 minút sa považuje za zabudnutý a odstráni sa.
- Záťaž: pri hotovom dni ide o krátke spustenie bashu raz za hodinu bez sieťovej komunikácie.

**Kedy skript beží v praxi:**

- Ak Mac o 9:05 spí, launchd úlohu spustí hneď po prebudení. Viac zmeškaných termínov sa spojí do jedného behu. Na MacBooku sa tak tapeta zmení pri prvom otvorení veka po 9:05.
- Ak je Mac o 9:05 vypnutý, termín sa nedobieha. Postará sa o to `RunAtLoad` pri nasledujúcom prihlásení a doplnková kontrola.
- Ak hlavný beh zlyhá (napr. sieť nie je dostupná ani po 10 minútach), dnešnú tapetu nastaví doplnková kontrola, keď bude sieť dostupná.
- **Otvorenie veka a zadanie hesla nie je prihlásenie**, ale prebudenie a odomknutie. `RunAtLoad` sa pri ňom nespustí.
- launchd nemá spúšťač na **odomknutie** ani **prebudenie**. Sledovať ich by si vyžadovalo stále bežiaci proces na pozadí (napr. JXA počúvajúci `com.apple.screenIsUnlocked`) alebo nástroj tretej strany (`sleepwatcher` cez Homebrew). Zámerne sa to nerobí.
- Pôvodne použitý `StartInterval = 86400` sa neosvedčil: launchd do intervalu nezapočítava čas spánku, takže na MacBooku, ktorý väčšinu času spí, skript niekoľko dní nezbehol (log 28. – 30. 11. 2026).

### Implementácia

- `curl` volá Bing API a sťahuje obrázky s časovými limitmi. Ak je Bing API nedostupné, hlavný beh to skúša znova každých 10 sekúnd počas 10 minút (`RETRY_SECONDS=600`, meria sa skutočný čas behu, nový pokus sa nezačne, ak by prekročil limit; posledný pokus môže trvať ešte najviac 35 s). Dôvod: launchd spúšťa zmeškaný termín hneď po prebudení, keď Wi-Fi ešte nie je pripojená (`curl: (6) Could not resolve host`, log 7. 12. 2026); 10 minút pokryje aj výber Wi-Fi a zadanie hesla. Log pri tom zapíše `Bing API unavailable (network not ready?), retrying for up to 10 minutes` a potom `Bing API reachable (attempt N)` alebo `ERROR: Bing API unavailable after N attempts`. Doplnková kontrola robí iba jeden pokus. (Verzia 1.4.1 mala 12 pokusov, asi 2 minúty.)
- `/usr/bin/osascript -l JavaScript` (JXA, súčasť macOS od 10.10) spracuje JSON cez `JSON.parse` bez `jq`. JSON sa odovzdáva ako argument. Pôvodne sa používal `/usr/bin/swift`, ten však na Macu bez *Command Line Developer Tools* nefunguje: systém ponúkne ich inštaláciu, skript medzitým skončí chybou a tapeta sa nezmení. Do skriptov preto nepridávať závislosti na Swift, Python 3 (`/usr/bin/python3` je tiež len zástupca CLT), `git` ani `make`.
- `sips -g pixelWidth -g pixelHeight` overuje rozmery nového súboru.
- `/usr/bin/osascript` cez `System Events` prejde všetky `desktops` a na každú nastaví obrázok. Vyžaduje povolenie *Automatizácia*. `desktops` obsahuje iba **aktuálne pripojené** monitory: monitor pripojený neskôr si ponechá svoju poslednú tapetu až do ďalšieho behu (9:05 alebo prihlásenie). Nastavenie tapety pre nepripojený monitor verejné API neumožňuje; zápis do interného úložiska `com.apple.wallpaper` je nedokumentovaný a zámerne sa nepoužíva.
- Pri opätovnom použití **existujúceho** obrázka sa rozmery znovu neoverujú. V tom sa vetva líši od Windows.
- `set -euo pipefail`, logovanie do `wallpaper.log` a pri chybe nenulový návratový kód.

### Odinštalovanie

`uninstall.sh` urobí `launchctl bootout`, zmaže plist, skripty (aj seba, čo je pri bashi bezpečné) aj logy a priečinok `daily` ponechá. Parameter `--remove-images` odstráni celý priečinok.

### Diagnostika

```bash
launchctl print gui/$(id -u)/local.bing.dailywallpaper
tail -f "$HOME/Library/Application Support/BingWallpaper/wallpaper.log"
tail -n 50 "$HOME/Library/Application Support/BingWallpaper/launchd.err.log"
bash "$HOME/Library/Application Support/BingWallpaper/Set-BingWallpaper.sh"
```

### Uzamknutá obrazovka

macOS vetva pozadie uzamknutej ani prihlasovacej obrazovky nenastavuje.

## 5. Porovnanie

| Funkcia | Windows | macOS |
|---|---|---|
| Bing API, región `sk-SK` | Áno | Áno |
| UHD → FHD | Áno | Áno |
| Cache `daily` | Áno, s kontrolou existujúceho obrázka | Áno, bez opätovnej validácie |
| Logovanie | `wallpaper.log` | `wallpaper.log` + launchd logy |
| Inštalátor pre aktuálneho používateľa | `install.cmd` → `BingWallpaper-Install-script.ps1` | `install.sh` |
| Odinštalátor | `uninstall.cmd` → `BingWallpaper-Uninstall-script.ps1` | `uninstall.sh` |
| Pri prihlásení | Áno | Áno (`RunAtLoad`, iba skutočné prihlásenie) |
| Pri odomknutí | Áno (`SessionUnlock`) | Nie |
| V pevný čas | Nie | Áno, denne o 9:05 (`StartCalendarInterval`), pri spánku po prebudení |
| Dobehnutie zlyhaného dňa | Nie (najbližšie odomknutie alebo prihlásenie) | Áno, kontrola približne každú hodinu po 9:05 |
| Nastavenie pracovnej plochy | Windows API | AppleScript / System Events |
| Uzamknutá obrazovka | Pokus cez WinRT | Nie |

## 6. Stav overenia

| Časť | Stav |
|---|---|
| Windows – `Set-BingWallpaper.ps1` + VBS cez Plánovač úloh | **Prevádzkovo overené** (log 26. 10. – 7. 11. 2026, pôvodná inštalácia s ručne importovaným XML) |
| Windows – `install.cmd`/`.ps1`, `uninstall.cmd`/`.ps1`, `-ExecutionPolicy Bypass` vo VBS | **Manuálne overené** 28. 11. 2026 na Windows 11 (spustené bez zvýšenia práv, UAC; na čisto štandardnom účte zatiaľ nepotvrdené): inštalácia, opakovaná inštalácia, beh z cesty s medzerou a diakritikou, cache, odinštalovanie, chybový kód pri chýbajúcom súbore. Trigger `SessionUnlock` vytvorený, reálne odomknutie zatiaľ nepotvrdené. |
| macOS – manuálne spustenie a `osascript` | **Manuálne overené** na Tahoe 26.6 |
| macOS – automatický beh po reštarte alebo prihlásení | **Nepotvrdené** |
| macOS – denný beh v pevný čas (`StartCalendarInterval`) | **Manuálne overené** 30. 11. 2026 na Macu: s dočasne nastaveným časom 17:45 launchd spustil skript presne o 17:45:00 |
| macOS – beh po prebudení, ak Mac v nastavený čas spal | **Prevádzkovo overené** (log 5. – 7. 12. 2026: beh 9:06, 9:21, 9:20 krátko po otvorení veka) |
| macOS – opakovanie pokusu, kým po prebudení nie je sieť (v1.4.1) | **Manuálne overené** 7. 12. 2026 na Macu (vypnutá Wi-Fi, `launchctl kickstart`, po zapnutí Wi-Fi úspech pri 5. pokuse po 41 s) |
| macOS – čakanie na sieť 10 minút, doplnková kontrola každú hodinu, `last-update`, zámok `.running` (v1.5) | **Manuálne overené** 7. 12. 2026 na Macu: doplnková kontrola bez siete (jeden pokus, `next check in about an hour`) a so sieťou (tapeta nastavená), tichá kontrola po hotovom dni (bez zápisu do logu). Ostatné prípady (tichá kontrola pred 9:05, zámok, 10-minútové čakanie) skúšobne spustené mimo Macu |
| Obe vetvy – súbor `VERSION`, výpis inštalácie / preinštalovania / upgradu, verzia v logu | **Windows: manuálne overené** 30. 11. 2026 (nová inštalácia, preinštalovanie, upgrade zo staršej verzie, chýbajúci `VERSION`, odinštalovanie). **macOS: manuálne overené** 30. 11. 2026 (upgrade z 1.3.1 na 1.4, verzia v logu) |
| macOS – čítanie JSON cez JXA namiesto Swiftu | **Manuálne overené** 28. 11. 2026 na Macu bez *Command Line Developer Tools* (inštalácia a okamžitá zmena tapety) |
| macOS – kopírovanie `uninstall.sh` pri inštalácii a výpis na konci | **Manuálne overené** 28. 11. 2026 na Macu |
| macOS – `uninstall.sh` | **Implementované, zatiaľ neotestované** |

## 7. Známe obmedzenia a plánované zlepšenia

1. **macOS:** aktualizácia pri odomknutí. launchd ju nepodporuje, vyžadovala by stále bežiaci proces (pozri časť 4). Zatiaľ ju nahrádza denný beh o 9:05, ktorý sa pri spánku spustí po prebudení.
2. **macOS:** validovať aj obrázky nájdené v cache.
3. **Obe vetvy:** automatické mazanie starých obrázkov alebo limit veľkosti cache.
4. **Obe vetvy:** konfigurácia mimo skriptu (región, diagnostický režim), aby úpravy prežili aktualizáciu.
5. **Windows:** voliteľný denný časový trigger pre počítače, ktoré sa dlho neodomykajú.
6. **macOS:** monitor pripojený po behu skriptu dostane novú tapetu až pri ďalšom behu (overené 30. 11. 2026). Doplnková kontrola (v1.5) to nerieši, lebo po hotovom dni zámerne nič nerobí. Možné rozšírenie: pri hotovom dni znova nastaviť tapetu z cache (bez siete); prepísalo by to však aj tapetu zmenenú používateľom ručne. Otestovať aj Spaces.

## 8. Pravidlá pre ďalší vývoj

- Zachovať samostatné Windows a macOS vetvy a neprenášať systémovo špecifické API medzi nimi.
- Zachovať prioritu UHD → FHD, cache a zrozumiteľné logovanie.
- Nevyžadovať administrátorské práva. Inštalovať iba pre aktuálneho používateľa.
- Do repozitára nikdy nezapisovať konkrétne používateľské mená, SID, doménové kontá ani firemné cesty.
- Neukladať do repozitára stiahnuté obrázky ani logy (pozri `.gitignore`).
- Pred vydaním novej verzie zmeniť číslo v súbore `VERSION`, aby sedelo s tagom `v<verzia>`. Premenované alebo zrušené súbory doplniť do zoznamu zastaraných súborov v inštalátoroch.
- Nové funkcie testovať na konkrétnej platforme a v dokumentácii rozlišovať **implementované**, **manuálne overené** a **plánované**.
- Skripty pre Windows PowerShell 5.1 písať v ASCII alebo ukladať ako UTF-8 s BOM, inak sa diakritika zobrazí nesprávne.
- Konce riadkov určuje `.gitattributes`: `.cmd`, `.ps1`, `.vbs` s CRLF, `.sh` s LF. Platí to aj pre ZIP stiahnutý z GitHubu.
