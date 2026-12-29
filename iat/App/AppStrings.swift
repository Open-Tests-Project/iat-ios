// The texts of the app itself, in the languages of the tests that come with
// it. The texts of a test (instructions, labels, results) are in its file,
// so one choice of language drives both.
//
// Written by scripts/texts.py: do not edit it. The texts are in
// texts/common.md, texts/iat.md and texts/ios.md.

import Foundation

struct AppStrings {
    let settings: String
    let cancel: String
    let done: String
    let ok: String
    let delete: String
    let test: String
    let session: String
    let participant: String
    let language: String
    let licence: String
    let stopTest: String
    let appVersion: String
    let licenceTitle: String
    let openSource: String
    let feedback: String
    let contact: String
    let partOfProject: String
    let licenceText: String
    let researchMode: String
    let savedSessions: String
    let noSessions: String
    let started: String
    let duration: String
    let device: String
    let deleteAllQuestion: String
    let export: String
    let exportFailed: String
    let tests: String
    let days: String
    let onlySomeDays: String
    let from: String
    let to: String
    let sessionsInExport: String
    let heldOfSaved: String
    let noMatch: String
    let wrongSide: String
    let scaleDescription: String
    let thankYou: String
    let handBack: String
    let stopTestQuestion: String
    let fastResponses: String
    let caveat: String
    let info: String
    let howItWorksTitle: String
    let referencesTitle: String
    let about: String
    let howItWorks: [String]
    let moreInfo: String
    let references: [String]
    let chooseTest: String
    let showScore: String
    let firstPairing: String
    let random: String
    let pairingFirst: String
    let pairingByParticipant: String
    let timePoint: String
    let timePointNone: String
    let answers: String
    let answersTouch: String
    let researchModeFooter: String
    let showScoreFooter: String
    let firstPairingFooter: String
    let timePointFooter: String
    let noSessionsHint: String
    let deleteAll: String
    let notValid: String
    let notScored: String
    let reliability: String
    let reliabilityRow: String
    let score: String
    let scoredTrials: String
    let fastTrials: String
    let errors: String
    let errorTrials: String
    let meanLatency: String
    let halves: String
    let deleteAllWarning: String
    let reliabilityFooter: String
    let timePoints: String
    let exportFooter: String
    let yes: String
    let no: String
    let answersKeyboard: String
    let answersNote: String
    let noKeyboard: String
    let answersFooter: String
    let keyboardInstructions: String
    let noKeyboardMessage: String

    static func `for`(_ language: String) -> AppStrings {
        switch language {
        case "it": .italian
        default: .english
        }
    }

    /// Fills the `{name}` places of `template`.
    static func fill(_ template: String, _ values: [String: String]) -> String {
        values.reduce(template) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
    }

    static let english = AppStrings(
        settings: "Settings",
        cancel: "Cancel",
        done: "Done",
        ok: "OK",
        delete: "Delete",
        test: "Test",
        session: "Session",
        participant: "Participant",
        language: "Language",
        licence: "Licence",
        stopTest: "Stop the test",
        appVersion: "App version",
        licenceTitle: "MIT License",
        openSource: "This app is free and open-source software, released under the MIT License. Source code: [github.com/Open-Tests-Project/iat-ios](https://github.com/Open-Tests-Project/iat-ios).",
        feedback: "To report a bug or suggest an improvement, [open an issue](https://github.com/Open-Tests-Project/iat-ios/issues) or [a pull request](https://github.com/Open-Tests-Project/iat-ios/pulls) on GitHub.",
        contact: "If you do not use GitHub, write to [zsimolabs@gmail.com](mailto:zsimolabs@gmail.com).",
        partOfProject: "Part of the [Open Tests Project](https://github.com/Open-Tests-Project)",
        licenceText: "THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.",
        researchMode: "Research mode",
        savedSessions: "Saved sessions",
        noSessions: "No saved sessions",
        started: "Started",
        duration: "Duration",
        device: "Device",
        deleteAllQuestion: "Delete all saved sessions?",
        export: "Export",
        exportFailed: "The export could not be written.",
        tests: "Tests",
        days: "Days",
        onlySomeDays: "Only some days",
        from: "From",
        to: "To",
        sessionsInExport: "Sessions in the export",
        heldOfSaved: "{held} of {saved}",
        noMatch: "No saved session matches these choices.",
        wrongSide: "Wrong side: press the other button",
        scaleDescription: "Score {score}, on a scale from {from} to {to}.",
        thankYou: "Thank you!",
        handBack: "The test is finished. Please hand the device back.",
        stopTestQuestion: "Stop the test? Your answers so far will be lost.",
        fastResponses: "{fast} of {total} responses were faster than {limit} ms.",
        caveat: "An IAT score describes this session only. Scores from the same person vary from one session to the next, so a single result is not a diagnosis and does not predict how anyone behaves.",
        info: "About the test",
        howItWorksTitle: "How it works",
        referencesTitle: "The app is based on these articles",
        about: "The Implicit Association Test (IAT) measures how strongly ideas and categories are associated in a person's automatic responses, from how quickly they sort words.",
        howItWorks: [
            "You will see a series of words to sort into groups as quickly as you can, making as few mistakes as possible. You answer with the two buttons at the bottom of the screen.",
            "At the end of the test, which takes about 5 minutes, the app gives a brief interpretation of your result, based on your response times. This interpretation is a hypothesis and makes no claim to absolute validity.",
        ],
        moreInfo: "For further information, visit the [Project Implicit website](https://implicit.harvard.edu/implicit/).",
        references: [
            "Nosek, B. A., Banaji, M. R., & Greenwald, A. G. (2002). Harvesting implicit group attitudes and beliefs from a demonstration website. *Group Dynamics, 6*(1), 101–115.",
            "Greenwald, A. G., Nosek, B. A., & Banaji, M. R. (2003). Understanding and using the Implicit Association Test: I. An improved scoring algorithm. *Journal of Personality and Social Psychology, 85*, 197–216.",
            "Lane, K. A., Banaji, M. R., Nosek, B. A., & Greenwald, A. G. (2007). Understanding and using the Implicit Association Test: IV. What we know (so far) (pp. 59–102). In B. Wittenbrink & N. S. Schwarz (Eds.), *Implicit measures of attitudes: Procedures and controversies*. New York: Guilford Press.",
            "Nosek, B. A., Greenwald, A. G., & Banaji, M. R. (2007). The Implicit Association Test at age 7: A methodological and conceptual review (pp. 265–292). In J. A. Bargh (Ed.), *Automatic processes in social thinking and behavior*. Psychology Press.",
        ],
        chooseTest: "Choose the test",
        showScore: "Show the score to the participant",
        firstPairing: "First pairing",
        random: "Random",
        pairingFirst: "{pairing} first",
        pairingByParticipant: "From the participant code",
        timePoint: "Time point",
        timePointNone: "None",
        answers: "Answers",
        answersTouch: "Touch screen",
        researchModeFooter: "For studies. Each finished session is saved on this device with every trial and response time, ready to export. Nothing is sent anywhere. Identify participants with a code, not a name.",
        showScoreFooter: "When off, the test ends with a thank-you screen. The score is still saved.",
        firstPairingFooter: "The pairing shown in the first combined blocks. The order shifts the score a little: balance it across participants, or leave it random. \"From the participant code\" balances it for you: a participant always has the same order, and codes that end in a number take turns.",
        timePointFooter: "A label saved with every session from now on, for example “before”, “after” or “2”. Leave it empty for none.",
        noSessionsHint: "Sessions finished in research mode appear here.",
        deleteAll: "Delete all",
        notValid: "not valid",
        notScored: "not scored",
        reliability: "Split-half reliability",
        reliabilityRow: "{name} ({sessions} sessions)",
        score: "D-score",
        scoredTrials: "Scored trials",
        fastTrials: "Faster than 300 ms",
        errors: "Errors",
        errorTrials: "Scored trials with an error",
        meanLatency: "Mean latency",
        halves: "D of odd and even trials",
        deleteAllWarning: "They will be removed from this device for good. Export them first if you need the data.",
        reliabilityFooter: "For each session the odd-numbered and the even-numbered trials are scored separately. The correlation between the two scores over the sessions, stepped up with the Spearman–Brown formula, is shown for a test with 10 or more scored sessions. With few sessions it is uncertain.",
        timePoints: "Time points",
        exportFooter: "One zip file: the trials table and the sessions table (CSV), the sessions as they were saved (JSON), the codebook of the two tables, and a file that says what the export holds. Nothing is sent anywhere: you choose where the file goes.",
        yes: "Yes",
        no: "No",
        answersKeyboard: "Keyboard",
        answersNote: "Answers: keyboard (E and I)",
        noKeyboard: "No keyboard connected",
        answersFooter: "With a keyboard connected to the device, the participant answers with the E key for the left and the I key for the right, and the buttons on the screen do not answer. Every session says which of the two it was answered with.",
        keyboardInstructions: "In this session you answer with the keyboard. The E key is the button on the left and the I key is the button on the right. Press the space bar to go on.",
        noKeyboardMessage: "This device is set to take the answers from a keyboard. Connect one, or choose the touch screen in the settings."
    )

    static let italian = AppStrings(
        settings: "Impostazioni",
        cancel: "Annulla",
        done: "Fine",
        ok: "OK",
        delete: "Elimina",
        test: "Test",
        session: "Sessione",
        participant: "Partecipante",
        language: "Lingua",
        licence: "Licenza",
        stopTest: "Interrompi il test",
        appVersion: "Versione dell'app",
        licenceTitle: "Licenza MIT",
        openSource: "Questa app è software libero e open source, rilasciato con licenza MIT. Codice sorgente: [github.com/Open-Tests-Project/iat-ios](https://github.com/Open-Tests-Project/iat-ios).",
        feedback: "Per segnalare un problema o suggerire un miglioramento, [apri una segnalazione](https://github.com/Open-Tests-Project/iat-ios/issues) o [una pull request](https://github.com/Open-Tests-Project/iat-ios/pulls) su GitHub.",
        contact: "Se non usi GitHub, scrivi a [zsimolabs@gmail.com](mailto:zsimolabs@gmail.com).",
        partOfProject: "Parte dell'[Open Tests Project](https://github.com/Open-Tests-Project)",
        licenceText: "THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.",
        researchMode: "Modalità ricerca",
        savedSessions: "Sessioni salvate",
        noSessions: "Nessuna sessione salvata",
        started: "Inizio",
        duration: "Durata",
        device: "Dispositivo",
        deleteAllQuestion: "Eliminare tutte le sessioni salvate?",
        export: "Esporta",
        exportFailed: "Non è stato possibile scrivere l'esportazione.",
        tests: "Test",
        days: "Giorni",
        onlySomeDays: "Solo alcuni giorni",
        from: "Dal",
        to: "Al",
        sessionsInExport: "Sessioni nell'esportazione",
        heldOfSaved: "{held} di {saved}",
        noMatch: "Nessuna sessione salvata corrisponde a queste scelte.",
        wrongSide: "Lato sbagliato: premi l'altro pulsante",
        scaleDescription: "Punteggio {score}, su una scala da {from} a {to}.",
        thankYou: "Grazie!",
        handBack: "Il test è terminato. Restituisci il dispositivo, per favore.",
        stopTestQuestion: "Vuoi interrompere il test? Le risposte date finora andranno perse.",
        fastResponses: "{fast} risposte su {total} sono state più veloci di {limit} ms.",
        caveat: "Un punteggio IAT descrive solo questa sessione. I punteggi della stessa persona variano da una sessione all'altra: un singolo risultato non è una diagnosi e non prevede il comportamento di nessuno.",
        info: "Informazioni sul test",
        howItWorksTitle: "Come funziona",
        referencesTitle: "L'app si basa su questi articoli",
        about: "L'Implicit Association Test (IAT) misura quanto idee e categorie sono associate nelle risposte automatiche di una persona, in base alla velocità con cui classifica le parole.",
        howItWorks: [
            "Viene presentata una serie di parole in sequenza, che devono essere classificate in base al gruppo di appartenenza, il più velocemente possibile e cercando di non commettere errori. Si risponde con i due pulsanti nella parte bassa dello schermo.",
            "Al termine del test, che dura circa 5 minuti, verrà fornita una breve interpretazione dei risultati basata sui tempi di risposta. Tale interpretazione è una semplice ipotesi e non ha alcuna pretesa di validità assoluta.",
        ],
        moreInfo: "Per informazioni dettagliate si rimanda al [sito del Project Implicit](https://implicit.harvard.edu/implicit/).",
        references: [
            "Nosek, B. A., Banaji, M. R., & Greenwald, A. G. (2002). Harvesting implicit group attitudes and beliefs from a demonstration website. *Group Dynamics, 6*(1), 101–115.",
            "Greenwald, A. G., Nosek, B. A., & Banaji, M. R. (2003). Understanding and using the Implicit Association Test: I. An improved scoring algorithm. *Journal of Personality and Social Psychology, 85*, 197–216.",
            "Lane, K. A., Banaji, M. R., Nosek, B. A., & Greenwald, A. G. (2007). Understanding and using the Implicit Association Test: IV. What we know (so far) (pp. 59–102). In B. Wittenbrink & N. S. Schwarz (Eds.), *Implicit measures of attitudes: Procedures and controversies*. New York: Guilford Press.",
            "Nosek, B. A., Greenwald, A. G., & Banaji, M. R. (2007). The Implicit Association Test at age 7: A methodological and conceptual review (pp. 265–292). In J. A. Bargh (Ed.), *Automatic processes in social thinking and behavior*. Psychology Press.",
        ],
        chooseTest: "Scegli il test",
        showScore: "Mostra il punteggio al partecipante",
        firstPairing: "Primo abbinamento",
        random: "Casuale",
        pairingFirst: "Prima {pairing}",
        pairingByParticipant: "Dal codice partecipante",
        timePoint: "Momento della rilevazione",
        timePointNone: "Nessuno",
        answers: "Risposte",
        answersTouch: "Touchscreen",
        researchModeFooter: "Per gli studi. Ogni sessione completata viene salvata su questo dispositivo con tutte le prove e i tempi di risposta, pronta per l'esportazione. Nessun dato viene inviato. Identifica i partecipanti con un codice, non con il nome.",
        showScoreFooter: "Se disattivato, il test termina con una schermata di ringraziamento. Il punteggio viene comunque salvato.",
        firstPairingFooter: "L'abbinamento mostrato nei primi blocchi combinati. L'ordine sposta leggermente il punteggio: bilancialo tra i partecipanti, oppure lascialo casuale. \"Dal codice partecipante\" lo bilancia per te: un partecipante ha sempre lo stesso ordine, e i codici che finiscono con un numero si alternano.",
        timePointFooter: "Un'etichetta salvata con ogni sessione da ora in poi, per esempio “prima”, “dopo” o “2”. Lasciala vuota per non usarla.",
        noSessionsHint: "Le sessioni completate in modalità ricerca compaiono qui.",
        deleteAll: "Elimina tutto",
        notValid: "non valida",
        notScored: "senza punteggio",
        reliability: "Affidabilità split-half",
        reliabilityRow: "{name} ({sessions} sessioni)",
        score: "D-score",
        scoredTrials: "Prove valutate",
        fastTrials: "Più veloci di 300 ms",
        errors: "Errori",
        errorTrials: "Prove valutate con un errore",
        meanLatency: "Latenza media",
        halves: "D delle prove dispari e pari",
        deleteAllWarning: "Verranno rimosse definitivamente da questo dispositivo. Esportale prima, se i dati ti servono.",
        reliabilityFooter: "Per ogni sessione le prove dispari e le prove pari ricevono un punteggio ciascuna. La correlazione fra i due punteggi nelle sessioni, corretta con la formula di Spearman-Brown, è mostrata per un test con almeno 10 sessioni con punteggio. Con poche sessioni è incerta.",
        timePoints: "Momenti della rilevazione",
        exportFooter: "Un file zip: la tabella delle prove e la tabella delle sessioni (CSV), le sessioni come sono state salvate (JSON), il codebook delle due tabelle e un file che dice cosa contiene l'esportazione. Niente viene inviato: scegli tu dove va il file.",
        yes: "Sì",
        no: "No",
        answersKeyboard: "Tastiera",
        answersNote: "Risposte: tastiera (E e I)",
        noKeyboard: "Nessuna tastiera collegata",
        answersFooter: "Con una tastiera collegata al dispositivo, il partecipante risponde con il tasto E per la sinistra e il tasto I per la destra, e i pulsanti sullo schermo non rispondono. Ogni sessione dice con quale dei due si è risposto.",
        keyboardInstructions: "In questa sessione si risponde con la tastiera. Il tasto E è il pulsante di sinistra e il tasto I è il pulsante di destra. Premi la barra spaziatrice per continuare.",
        noKeyboardMessage: "Questo dispositivo è impostato per ricevere le risposte da una tastiera. Collegane una, oppure scegli il touchscreen nelle impostazioni."
    )
}
