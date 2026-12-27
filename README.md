<p align="center">
  <img src="Docs/banner.svg" width="100%" alt="Duinlicht — Achtergronden voor macOS">
</p>

<p align="center">
  Gemaakt door <a href="https://github.com/QuietPixel404"><strong>QuietPixel</strong></a> &nbsp; · &nbsp; macOS 14+ &nbsp; · &nbsp; SwiftUI &nbsp; · &nbsp; Nederlands &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <a href="#installatie">Installatie</a> &nbsp; · &nbsp;
  <a href="#bediening">Bediening</a> &nbsp; · &nbsp;
  <a href="#privacy">Privacy</a> &nbsp; · &nbsp;
  <a href="https://github.com/QuietPixel404/Duinlicht/issues">Probleem melden</a>
</p>

Duinlicht brengt de achtergronden van Wallhaven naar je Mac. Zoek bijvoorbeeld op **noorderlicht**, bekijk de resultaten in het fotorooster en kies met één klik je nieuwe achtergrond. Je hebt geen account of API-sleutel nodig.

## Vier duinlandschappen

Deze vier illustraties staan ook offline voor je klaar. Klik op een landschap voor de volledige versie van 5120 × 2880 pixels.

| [![Avondgloed](Docs/dune-0.jpg)](Assets/dune-0.png) | [![Zeebries](Docs/dune-1.jpg)](Assets/dune-1.png) | [![Maanlicht](Docs/dune-2.jpg)](Assets/dune-2.png) | [![Amber](Docs/dune-3.jpg)](Assets/dune-3.png) |
|:---:|:---:|:---:|:---:|
| Avondgloed | Zeebries | Maanlicht | Amber |

## Installatie

Je hebt macOS 14 of hoger nodig, met Swift 6 en de macOS SDK. De app is getest op Apple Silicon met Swift 6.4.

1. Klik bovenaan deze pagina op **Code → Download ZIP**.
2. Pak het zipbestand uit. Klik in Finder met de rechtermuisknop op de uitgepakte map en kies **Nieuwe Terminal bij map** onder **Voorzieningen**.
3. Voer in dat venster de volgende opdrachten uit.

```sh
bash build.sh
open Duinlicht.app
```

Het script bouwt de app voor jouw Mac en ondertekent die lokaal. Apple heeft deze build niet genotariseerd.

## Bediening

| Actie | Zo werkt het |
|---|---|
| Zoeken | Druk op **⌘F** en typ een zoekterm. Scroll verder om meer resultaten te laden. |
| Bladeren | Klik op een miniatuur en gebruik de pijlen in de grote weergave. Met de schuifregelaar pas je het rooster aan. |
| Favorieten bewaren | Klik op het hartje of gebruik het contextmenu van een miniatuur. |
| Lokale foto’s toevoegen | Gebruik **⌘O**. De bestanden blijven op hun oorspronkelijke locatie. |
| Een kopie bewaren | Gebruik **⌘S** en kies een map. |
| Meerdere schermen instellen | Open de instellingen met **⌘,** en kies of de achtergrond op alle schermen verschijnt. |

**Automatisch wisselen** staat standaard uit. Kies in de instellingen voor elk uur, dagelijks of wekelijks. Duinlicht kiest uit je favorieten. Zolang die lijst leeg is, gebruikt de app de vier duinlandschappen. Je kunt het venster sluiten en Duinlicht in de menubalk laten draaien.

## Privacy

De [Wallhaven-API](https://www.whvn.cc/help/api) ontvangt je zoekterm en filters. Duinlicht vertaalt enkele Nederlandse zoekwoorden naar het Engels en doet maximaal 45 zoekverzoeken per minuut. Alleen liggende afbeeldingen vanaf 3840 × 2160 met het SFW-label van Wallhaven komen in het rooster. Dat label is geen garantie voor de inhoud.

Instellingen, favorieten en de laatste 50 gebruikte achtergronden blijven op je Mac. Gedownloade originelen staan in `~/Library/Application Support/Duinlicht`. Favorieten uit eerdere versies kunnen nog afbeeldingen bij hun oorspronkelijke aanbieders ophalen.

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
