<p align="center">
  <img src="Docs/showcase.png" width="100%" alt="Duinlicht voor macOS. Illustratie van de galerij met Avondgloed als voorvertoning en vier duinlandschappen in het rooster.">
</p>

<h1 align="center">Duinlicht voor macOS</h1>

<p align="center">
  Zoek 4K-achtergronden op Wallhaven, voeg je eigen foto’s toe en laat je Mac wisselen tussen je favorieten.
</p>

<p align="center">
  <a href="https://github.com/QuietPixel404/Duinlicht/archive/refs/heads/main.zip"><img src="Docs/download.svg" width="220" height="44" alt="Download broncode (ZIP)"></a>
</p>

<p align="center">
  <strong>macOS 14+</strong> &nbsp; · &nbsp; SwiftUI &nbsp; · &nbsp; Nederlands &nbsp; · &nbsp; <a href="LICENSE">MIT</a> &nbsp; · &nbsp; Door <a href="https://github.com/QuietPixel404">QuietPixel</a>
</p>

<p align="center">
  <a href="#installatie">Installatie</a> &nbsp; · &nbsp;
  <a href="#galerij">5K-galerij</a> &nbsp; · &nbsp;
  <a href="#sneltoetsen">Sneltoetsen</a> &nbsp; · &nbsp;
  <a href="#vragen">Veelgestelde vragen</a> &nbsp; · &nbsp;
  <a href="https://github.com/QuietPixel404/Duinlicht/issues">Probleem melden</a>
</p>

## Van zoekterm naar bureaublad

1. **Ontdek.** Typ bijvoorbeeld **noorderlicht** in de zoekbalk. De foto’s verschijnen direct in het rooster. Scroll omlaag voor meer resultaten of blader door *Populair*, *Nieuwste* en *Willekeurig*.
2. **Kies.** Klik op een miniatuur voor de grote voorvertoning. Blader met de pijltjes, bewaar je favorieten met het hartje of kies **Stel in als achtergrond**.
3. **Laat Duinlicht wisselen.** Kies in **Instellingen** voor elk uur, dagelijks of wekelijks. Je kunt het venster sluiten. De app blijft in de menubalk draaien.

## Installatie

De download bevat de **broncode**. Je bouwt de app eenmalig op je eigen Mac met Swift 6 en de macOS SDK. Duinlicht is getest op Apple Silicon met Swift 6.4.

1. [Download de ZIP](https://github.com/QuietPixel404/Duinlicht/archive/refs/heads/main.zip) en pak die uit.
2. Klik in Finder met de rechtermuisknop op de uitgepakte map en kies **Voorzieningen → Nieuwe Terminal bij map**.
3. Voer de volgende opdrachten uit.

```sh
bash build.sh
open Duinlicht.app
```

Je vindt **Duinlicht.app** daarna in de projectmap. Je kunt de app naar **Apps** slepen. Het script ondertekent de app lokaal. Apple heeft deze build niet genotariseerd.

<details>
<summary><strong>Installeren met Git</strong></summary>

```sh
git clone https://github.com/QuietPixel404/Duinlicht.git
cd Duinlicht
bash build.sh
open Duinlicht.app
```

</details>

## Galerij

Vier duinlandschappen, speciaal voor Duinlicht gemaakt. Klik op een afbeelding om de **5K-versie** te openen. Je kunt ze ook zonder internet gebruiken.

| [![Avondgloed](Docs/dune-0.jpg)](Assets/dune-0.png) | [![Zeebries](Docs/dune-1.jpg)](Assets/dune-1.png) | [![Maanlicht](Docs/dune-2.jpg)](Assets/dune-2.png) | [![Amber](Docs/dune-3.jpg)](Assets/dune-3.png) |
|:---:|:---:|:---:|:---:|
| Avondgloed | Zeebries | Maanlicht | Amber |

## Sneltoetsen

| Toetsen | Actie |
| --- | --- |
| <kbd>⌘</kbd> <kbd>F</kbd> | Zoeken op Wallhaven |
| <kbd>⌘</kbd> <kbd>O</kbd> | Lokale foto’s toevoegen |
| <kbd>⌘</kbd> <kbd>S</kbd> | De geselecteerde afbeelding bewaren |
| <kbd>⌘</kbd> <kbd>,</kbd> | Instellingen openen |

## Vragen

<details>
<summary><strong>Heb ik een account of API-sleutel nodig?</strong></summary>

Nee. Duinlicht zoekt zonder account via de [Wallhaven-API](https://www.whvn.cc/help/api). De app toont alleen liggende afbeeldingen vanaf 3840 × 2160 pixels met het SFW-label van Wallhaven. Dit label biedt geen garantie voor de inhoud. Probeer een Engelse zoekterm als je weinig resultaten ziet.

</details>

<details>
<summary><strong>Hoe gebruik ik meerdere beeldschermen?</strong></summary>

Schakel in **Instellingen** de optie **Gebruik alle beeldschermen** in. De volgende achtergrond verschijnt dan op al je aangesloten schermen.

</details>

<details>
<summary><strong>Welke achtergrond kiest Duinlicht automatisch?</strong></summary>

Automatisch wisselen staat standaard uit. Als je het inschakelt, kiest Duinlicht uit je favorieten. Heb je nog geen favorieten, dan gebruikt de app de vier duinlandschappen.

</details>

<details>
<summary><strong>Welke gegevens blijven op mijn Mac?</strong></summary>

Instellingen, favorieten en de geschiedenis van maximaal 50 achtergronden blijven lokaal. Eigen foto’s blijven op hun oorspronkelijke locatie. Duinlicht bewaart gedownloade originelen in `~/Library/Application Support/Duinlicht`.

Wallhaven ontvangt je zoekterm en filters. Duinlicht vertaalt enkele Nederlandse zoekwoorden naar het Engels en doet maximaal 45 zoekverzoeken per minuut. Miniaturen en originelen komen rechtstreeks van Wallhaven. Oude favorieten kunnen nog verbinding maken met hun oorspronkelijke aanbieder.

</details>

<details>
<summary><strong>Ontwikkeling en tests</strong></summary>

Voer vanuit de projectmap de tests uit voor de lokale afbeeldingen, filters, sortering en verzoeklimiet.

```sh
swiftc -swift-version 6 Model.swift Wallhaven.swift Tests/Checks.swift -o /tmp/duinlicht-tests
/tmp/duinlicht-tests
```

Met `bash Tools/art.sh` genereer je de oorspronkelijke appillustraties opnieuw. Het projectlogo is beschikbaar als [SVG](Docs/logo.svg) en [PNG](Docs/logo.png).

</details>

## Licentie

De broncode en eigen illustraties vallen onder de [MIT-licentie](LICENSE). De afbeeldingen van Wallhaven blijven eigendom van hun makers en worden niet meegeleverd. Lees de [voorwaarden van Wallhaven](https://www.whvn.cc/terms) voor hergebruik.

Duinlicht is een onafhankelijk project gebaseerd op [Unsplash Wallpapers](https://github.com/soroushchehresa/unsplash-wallpapers). De oorspronkelijke licentietekst is behouden.
