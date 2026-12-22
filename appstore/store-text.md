# App Store text – version 2.0

App Store Connect app id 775872487, bundle id `com.zsimolabs.iat`.

## URLs

- **Support URL:** https://open-tests-project.github.io/iat-ios/
- **Privacy Policy URL:** https://open-tests-project.github.io/iat-ios/privacy.html

The pages are served by GitHub Pages from `docs/` on `master`.

## What's New in This Version

### English (U.K. / U.S.)

A new version, rewritten from the ground up.

• Three tests: Gender–Career, Gender–Science and Flowers–Insects
• Your score on a scale, with a note on what a single session can and cannot tell
• Research mode for studies: sessions are saved on the device with every response time and can be exported as CSV and JSON
• Larger text, VoiceOver, dark mode and iPad are supported throughout
• More precise timing of the words and of your answers

### Italiano

Una nuova versione, riscritta da zero.

• Tre test: Genere–Lavoro, Genere–Scienze e Fiori–Insetti
• Il punteggio su una scala, con una nota su cosa può dire e cosa non può dire una singola sessione
• Modalità ricerca per gli studi: le sessioni vengono salvate sul dispositivo con ogni tempo di risposta e si possono esportare in CSV e JSON
• Supporto completo per testo più grande, VoiceOver, modalità scura e iPad
• Misura più precisa dei tempi di comparsa delle parole e delle risposte

## Description

### English

The Implicit Association Test (IAT) measures how quickly you associate concepts. Words appear one at a time and you sort them into categories as fast as you can with two buttons.

• Three tests: Gender–Career, Gender–Science and Flowers–Insects
• 7 short blocks, about 5 minutes
• IAT score (D-score) calculated with the improved scoring algorithm (Greenwald, Nosek & Banaji, 2003), shown on a scale with a short interpretation
• Research mode: save each session on the device with every trial and response time, and export them as CSV and JSON
• English and Italian
• No account, no internet connection needed, no data collected
• Free and open source

The result is meant for education and self-reflection. It is not a diagnosis, and a single test is not an absolute measure of anyone's beliefs or behaviour.

### Italiano

L'Implicit Association Test (IAT) misura la velocità con cui associ dei concetti. Le parole compaiono una alla volta e vanno classificate nelle categorie il più velocemente possibile con due pulsanti.

• Tre test: Genere–Lavoro, Genere–Scienze e Fiori–Insetti
• 7 brevi blocchi, circa 5 minuti
• Punteggio IAT (D-score) calcolato con l'algoritmo di Greenwald, Nosek e Banaji (2003), mostrato su una scala con una breve interpretazione
• Modalità ricerca: ogni sessione viene salvata sul dispositivo con tutte le prove e i tempi di risposta, e si può esportare in CSV e JSON
• In italiano e in inglese
• Nessun account, nessuna connessione internet richiesta, nessun dato raccolto
• Gratuita e open source

Il risultato ha uno scopo educativo e di riflessione personale. Non è una diagnosi, e un singolo test non è una misura assoluta delle convinzioni o dei comportamenti di nessuno.

## Keywords

Apple's limit is 100 characters. "IAT" is left out because it's already in the app name.

- **English** (100): `implicit,association,bias,psychology,gender,career,science,stereotype,reaction time,research,D-score`
- **Italiano** (96): `implicito,associazione,pregiudizio,psicologia,genere,lavoro,scienze,stereotipi,tempi di reazione`

## App Privacy

Data Not Collected. The app makes no network requests. Research mode keeps the saved sessions only on the device; they leave it only when the user exports them through the share sheet.

## Notes

- Don't mention Harvard or Project Implicit in the store text. App Review can read it as implying an endorsement the app doesn't have. The link to their site inside the app is fine.
- `docs/privacy.html` is effective from 21 December 2026, the day 2.0 was merged to `master`: it describes research mode, which 1.x doesn't have. Change the date whenever the page changes.
- Version 2.0 is build 2026122201 (2026122101, uploaded on 21 December, divided the standard deviation by n; do not submit it).
- Screenshots are in `appstore/screenshots/<language>/`, numbered in upload order. They're made by `scripts/screenshots.sh` (see `iatUITests/Features/Screenshots.feature`), in light mode at the default text size:
  - `iphone-63-*` for "iPhone with Dynamic Island (medium display)" (1206×2622, iPhone 17 simulator). App Store Connect rejected the 6.9" size (1320×2868) for this slot.
  - `ipad-13-*` for "iPad 13" display" (2064×2752, iPad Pro 13-inch simulator).
  - The 1.x screenshots are in git history (tag `v1.1`).
