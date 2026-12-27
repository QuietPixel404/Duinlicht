# Duinlicht 3.1

Een Nederlandstalige SwiftUI-app voor macOS. Bekijk populaire, nieuwe en willekeurige achtergronden van Wallhaven of blader door vijf categorieën. De app bevat ook vier eigen 5K-illustraties.

## Gebruik

Met de schuifregelaar boven het rooster stel je de grootte van de miniaturen in. Klik op een foto voor de grote weergave en blader met de pijltjes. Met een rechtermuisklik kun je een foto bewaren, als favoriet markeren of als achtergrond instellen.

- Zoek met ⌘F. Resultaten verschijnen in het fotorooster. Scroll omlaag om meer te laden. Een aantal Nederlandse zoektermen wordt vertaald naar het Engels.
- De app vraagt uitsluitend SFW-resultaten op en controleert het label, de liggende oriëntatie en minimaal 3840 × 2160 pixels. De classificatie komt van Wallhaven.
- Klik een miniatuur aan voor de grote voorvertoning. Met het hartje bewaar je een favoriet. Met ⌘S bewaar je een kopie. Met ⌘O voeg je lokale bestanden toe zonder ze te verplaatsen.
- Open Instellingen met ⌘, voor automatisch wisselen, meerdere schermen en weergave. Sluit het venster om de app in de menubalk te laten draaien. Automatisch wisselen staat standaard uit en kiest uit favorieten of de vier eigen illustraties.

## Netwerk en rechten

De [Wallhaven-API](https://www.whvn.cc/help/api) ontvangt zoektermen en filters zonder API-sleutel. De app wacht een halve seconde na het typen en doet maximaal 45 zoekverzoeken per minuut. Miniaturen en originelen komen rechtstreeks van Wallhaven. Eerdere favorieten en geschiedenis kunnen nog afbeeldingen bij hun oorspronkelijke aanbieders ophalen. Instellingen en de laatste 50 gebruikte achtergronden blijven lokaal. De app bewaart gedownloade originelen in `~/Library/Application Support/Duinlicht`.

De broncode en de eigen illustraties vallen onder de [MIT-licentie](LICENSE). Externe afbeeldingen zijn eigendom van hun makers en worden niet meegeleverd. Zie de [voorwaarden van Wallhaven](https://www.whvn.cc/terms). Duinlicht is onafhankelijk en gebaseerd op [Unsplash Wallpapers](https://github.com/soroushchehresa/unsplash-wallpapers). De oorspronkelijke licentietekst is behouden.

## Bouwen

Gebruik op macOS 14 of hoger een recente Swift 6-toolchain met de macOS SDK. Getest op Apple Silicon met Swift 6.4. Voer in de projectmap uit

```sh
./build.sh
open Duinlicht.app
```

Het script bouwt voor de architectuur van je Mac en ondertekent de app lokaal. Apple heeft deze lokale build niet genotariseerd. De PNG-bestanden staan in de repository. Je kunt ze opnieuw maken met `bash Tools/art.sh`.

## Tests

```sh
swiftc -swift-version 6 Model.swift Wallhaven.swift Tests/Checks.swift -o /tmp/duinlicht-tests
/tmp/duinlicht-tests
```
