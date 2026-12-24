//
//  ResearchStrings.swift
//  iat
//
//  Text of the research-mode screens, in the languages of the test definitions.
//

import Foundation
import IATCore

struct ResearchStrings {
    var settings: String
    var done: String
    var cancel: String
    var test: String
    var chooseTest: String
    var researchMode: String
    var researchModeFooter: String
    var showScore: String
    var showScoreFooter: String
    var firstPairing: String
    var firstPairingFooter: String
    var random: String
    /// "%@ first", with the pairing in place of %@.
    var pairingFirst: String
    var savedSessions: String
    var noSessions: String
    var noSessionsHint: String
    var export: String
    var exportFailed: String
    /// What an export is, under the choices of the export page.
    var exportAbout: String
    var exportTests: String
    var exportTimePoints: String
    var exportDays: String
    var exportSomeDays: String
    var exportFirstDay: String
    var exportLastDay: String
    /// "%d of %d": how many saved sessions the export will hold.
    var exportCount: String
    var exportSessions: String
    var exportNone: String
    var delete: String
    var deleteAll: String
    var deleteAllQuestion: String
    var deleteAllWarning: String
    var notValid: String
    var notScored: String
    var thankYou: String
    var handBack: String
    var timePoint: String
    var timePointNone: String
    var timePointFooter: String
    var answers: String
    var answersTouch: String
    var answersKeyboard: String
    var answersFooter: String
    /// On the first screen, while the keyboard is chosen.
    var answersNote: String
    /// Added to the instructions of every block of a session answered with the keyboard.
    var keyboardInstructions: String
    var noKeyboard: String
    var noKeyboardMessage: String
    var reliability: String
    /// "%@ (%d sessions)", with the test's name and the number of sessions.
    var reliabilityRow: String
    var reliabilityFooter: String

    // Session details
    var session: String
    var participant: String
    var started: String
    var duration: String
    var language: String
    var score: String
    var scoredTrials: String
    var fastTrials: String
    var errors: String
    var errorTrials: String
    var meanLatency: String
    var halves: String
    var device: String
    var appVersion: String
    var yes: String
    var no: String

    static func `for`(_ language: String) -> ResearchStrings {
        language == "it" ? .italian : .english
    }

    static let english = ResearchStrings(
        settings: "Settings",
        done: "Done",
        cancel: "Cancel",
        test: "Test",
        chooseTest: "Choose the test",
        researchMode: "Research mode",
        researchModeFooter: "For studies. Each finished session is saved on this device with every trial and response time, ready to export. Nothing is sent anywhere. Identify participants with a code, not a name.",
        showScore: "Show the score to the participant",
        showScoreFooter: "When off, the test ends with a thank-you screen. The score is still saved.",
        firstPairing: "First pairing",
        firstPairingFooter: "The pairing shown in the first combined blocks. Its order shifts the score a little: balance it across participants, or leave it random.",
        random: "Random",
        pairingFirst: "%@ first",
        savedSessions: "Saved sessions",
        noSessions: "No saved sessions",
        noSessionsHint: "Sessions finished in research mode appear here.",
        export: "Export",
        exportFailed: "The export could not be written.",
        exportAbout: "One zip file: the trials table and the sessions table (CSV), the sessions as they were saved (JSON), the codebook of the two tables, and a file that says what the export holds. Nothing is sent anywhere: you choose where the file goes.",
        exportTests: "Tests",
        exportTimePoints: "Time points",
        exportDays: "Days",
        exportSomeDays: "Only some days",
        exportFirstDay: "From",
        exportLastDay: "To",
        exportCount: "%d of %d",
        exportSessions: "Sessions in the export",
        exportNone: "No saved session matches these choices.",
        delete: "Delete",
        deleteAll: "Delete all",
        deleteAllQuestion: "Delete all saved sessions?",
        deleteAllWarning: "They will be removed from this device for good. Export them first if you need the data.",
        notValid: "not valid",
        notScored: "not scored",
        thankYou: "Thank you!",
        handBack: "The test is finished. Please hand the device back.",
        timePoint: "Time point",
        timePointNone: "None",
        timePointFooter: "A label saved with every session from now on, for example “before”, “after” or “2”. Leave it empty for none.",
        answers: "Answers",
        answersTouch: "Touch screen",
        answersKeyboard: "Keyboard",
        answersFooter: "With a keyboard connected to the device, the participant answers with the E key for the left and the I key for the right, and the buttons on the screen do not answer. Every session says which of the two it was answered with.",
        answersNote: "Answers: keyboard (E and I)",
        keyboardInstructions: "In this session you answer with the keyboard. The E key is the button on the left and the I key is the button on the right. Press the space bar to go on.",
        noKeyboard: "No keyboard connected",
        noKeyboardMessage: "This device is set to take the answers from a keyboard. Connect one, or choose the touch screen in the settings.",
        reliability: "Split-half reliability",
        reliabilityRow: "%@ (%d sessions)",
        reliabilityFooter: "For each session the odd-numbered and the even-numbered trials are scored separately. The correlation between the two scores over the sessions, stepped up with the Spearman–Brown formula, is shown for a test with 10 or more scored sessions. With few sessions it is uncertain.",
        session: "Session",
        participant: "Participant",
        started: "Started",
        duration: "Duration",
        language: "Language",
        score: "D-score",
        scoredTrials: "Scored trials",
        fastTrials: "Faster than 300 ms",
        errors: "Errors",
        errorTrials: "Scored trials with an error",
        meanLatency: "Mean latency",
        halves: "D of odd and even trials",
        device: "Device",
        appVersion: "App version",
        yes: "Yes",
        no: "No")

    static let italian = ResearchStrings(
        settings: "Impostazioni",
        done: "Fine",
        cancel: "Annulla",
        test: "Test",
        chooseTest: "Scegli il test",
        researchMode: "Modalità ricerca",
        researchModeFooter: "Per gli studi. Ogni sessione completata viene salvata su questo dispositivo con tutte le prove e i tempi di risposta, pronta per l'esportazione. Nessun dato viene inviato. Identificate i partecipanti con un codice, non con il nome.",
        showScore: "Mostra il punteggio al partecipante",
        showScoreFooter: "Se disattivato, il test termina con una schermata di ringraziamento. Il punteggio viene comunque salvato.",
        firstPairing: "Primo abbinamento",
        firstPairingFooter: "L'abbinamento mostrato nei primi blocchi combinati. L'ordine sposta leggermente il punteggio: bilanciatelo tra i partecipanti, oppure lasciatelo casuale.",
        random: "Casuale",
        pairingFirst: "Prima %@",
        savedSessions: "Sessioni salvate",
        noSessions: "Nessuna sessione salvata",
        noSessionsHint: "Le sessioni completate in modalità ricerca compaiono qui.",
        export: "Esporta",
        exportFailed: "Non è stato possibile scrivere l'esportazione.",
        exportAbout: "Un file zip: la tabella delle prove e la tabella delle sessioni (CSV), le sessioni come sono state salvate (JSON), il codebook delle due tabelle e un file che dice cosa contiene l'esportazione. Niente viene inviato: scegli tu dove va il file.",
        exportTests: "Test",
        exportTimePoints: "Momenti di rilevazione",
        exportDays: "Giorni",
        exportSomeDays: "Solo alcuni giorni",
        exportFirstDay: "Dal",
        exportLastDay: "Al",
        exportCount: "%d di %d",
        exportSessions: "Sessioni nell'esportazione",
        exportNone: "Nessuna sessione salvata corrisponde a queste scelte.",
        delete: "Elimina",
        deleteAll: "Elimina tutto",
        deleteAllQuestion: "Eliminare tutte le sessioni salvate?",
        deleteAllWarning: "Verranno rimosse definitivamente da questo dispositivo. Esportatele prima, se i dati vi servono.",
        notValid: "non valida",
        notScored: "senza punteggio",
        thankYou: "Grazie!",
        handBack: "Il test è terminato. Restituite il dispositivo, per favore.",
        timePoint: "Momento della rilevazione",
        timePointNone: "Nessuno",
        timePointFooter: "Un'etichetta salvata con ogni sessione da ora in poi, per esempio “prima”, “dopo” o “2”. Lasciatela vuota per non usarla.",
        answers: "Risposte",
        answersTouch: "Touchscreen",
        answersKeyboard: "Tastiera",
        answersFooter: "Con una tastiera collegata al dispositivo, il partecipante risponde con il tasto E per la sinistra e il tasto I per la destra, e i pulsanti sullo schermo non rispondono. Ogni sessione dice con quale dei due si è risposto.",
        answersNote: "Risposte: tastiera (E e I)",
        keyboardInstructions: "In questa sessione si risponde con la tastiera. Il tasto E è il pulsante di sinistra e il tasto I è il pulsante di destra. Premete la barra spaziatrice per continuare.",
        noKeyboard: "Nessuna tastiera collegata",
        noKeyboardMessage: "Questo dispositivo è impostato per ricevere le risposte da una tastiera. Collegatene una, oppure scegliete il touchscreen nelle impostazioni.",
        reliability: "Affidabilità split-half",
        reliabilityRow: "%@ (%d sessioni)",
        reliabilityFooter: "Per ogni sessione le prove dispari e le prove pari ricevono un punteggio ciascuna. La correlazione fra i due punteggi nelle sessioni, corretta con la formula di Spearman-Brown, è mostrata per un test con almeno 10 sessioni con punteggio. Con poche sessioni è incerta.",
        session: "Sessione",
        participant: "Partecipante",
        started: "Inizio",
        duration: "Durata",
        language: "Lingua",
        score: "D-score",
        scoredTrials: "Prove valutate",
        fastTrials: "Più veloci di 300 ms",
        errors: "Errori",
        errorTrials: "Prove valutate con un errore",
        meanLatency: "Latenza media",
        halves: "D delle prove dispari e pari",
        device: "Dispositivo",
        appVersion: "Versione dell'app",
        yes: "Sì",
        no: "No")
}

extension ResearchStrings {
    /// The label of a pairing order for a test, for example "Male + Career first".
    func label(for order: PairingOrder, in definition: TestDefinition, language: String) -> String {
        guard order != .random else { return random }
        let reference = definition.reference
        let attribute = order == .referenceFirst
            ? reference.attribute
            : definition.attributes.first { $0.id != reference.attribute }?.id ?? reference.attribute
        func label(_ id: String) -> String { definition.category(id)?.label[language] ?? id }
        return String(format: pairingFirst, "\(label(reference.target)) + \(label(attribute))")
    }
}

extension SessionRecord {
    /// The D-score with three decimals and a dot, as the result screen shows it.
    var formattedScore: String? {
        guard let d = score?.d else { return nil }
        return Self.formatted(d, decimals: 3)
    }

    /// A number with a dot, whatever the device's region, as in the exported files.
    static func formatted(_ value: Double, decimals: Int) -> String {
        String(format: "%.\(decimals)f", locale: Locale(identifier: "en_US_POSIX"), value)
    }
}
