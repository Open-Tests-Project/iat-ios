//
//  EditorStrings.swift
//  iat
//
//  Text of the test editor, in the languages of the app.
//

import Foundation
import IATCore

struct EditorStrings {
    // Starting
    var newTest: String
    var standardTest: String
    var singleTargetTest: String
    var copies: String
    /// With the test's name in place of %@.
    var copyOf: String
    var copySuffix: String
    var yourTests: String
    var yourTestsFooter: String

    // The editor
    var newTestTitle: String
    var editTestTitle: String
    var save: String
    var name: String
    var identifier: String
    var identifierFooter: String
    var identifierFixedFooter: String
    var version: String
    /// "%1$d blocks, %2$d trials".
    var structure: String
    var editedLanguage: String
    var languages: String
    var categories: String
    var categoriesFooter: String
    var target: String
    var attribute: String
    /// "%d words".
    var wordCount: String
    /// "%d pictures".
    var pictureCount: String
    var pictures: String
    var picturesFooter: String
    var addFromPhotos: String
    var addFromFiles: String
    var addingPictures: String
    /// With a count in place of %d.
    var unreadablePictures: String
    /// With a count in place of %d.
    var noRoomForPictures: String
    var picture: String
    /// With the picture's name in place of %@.
    var pictureNameFooter: String
    /// With the picture's name in place of %@.
    var pictureNameRefused: String
    var pictureDescription: String
    var pictureDescriptionFooter: String
    var noDescription: String
    /// Width, height, kilobytes and "PNG" or "JPEG".
    var pictureFacts: String
    var removePicture: String
    var label: String
    var words: String
    var wordsFooter: String
    var positiveScore: String
    var positiveScoreFooter: String
    var texts: String
    var startScreen: String
    var instructions: String
    var result: String
    var buttons: String
    var file: String
    var licence: String
    var licencePlaceholder: String
    var sources: String
    var sourcesFooter: String
    var check: String
    var ready: String
    var tryIt: String
    var tryItFooter: String
    var discardQuestion: String
    var discard: String
    var cannotSave: String
    var notReady: String

    // Languages
    var defaultLanguage: String
    var addLanguage: String
    var languageCode: String
    var languagesFooter: String
    /// With the language in place of %@.
    var removeLanguage: String
    var languageExists: String

    // Text fields
    var description: String
    var testType: String
    var askName: String
    var nameLabel: String
    var unknownName: String
    var startButton: String
    var continueButton: String
    var leftButton: String
    var rightButton: String
    var orWord: String
    /// "Block %1$d · %2$d trials".
    var block: String
    var instructionsFooter: String
    var aboveScore: String
    var beforeResultText: String
    var resultTexts: String
    var resultTextsFooter: String
    var writeFromNames: String
    var notValidText: String
    var moreInfo: String

    // Sharing
    var edit: String
    var shareFile: String
    var shareStudy: String
    var shareStudyFooter: String

    // Issues. %1$@ is a category, %2$@ a word, and so on.
    var noName: String
    var invalidID: String
    var idTaken: String
    var noVersion: String
    var noLabel: String
    var noWords: String
    var repeatedWord: String
    var sharedWord: String
    var noButtonText: String
    var invalidLanguage: String
    var pictureNamedAsWord: String

    static func `for`(_ language: String) -> EditorStrings {
        language == "it" ? .italian : .english
    }

    static let english = EditorStrings(
        newTest: "New test…",
        standardTest: "Standard IAT (two targets)",
        singleTargetTest: "Single-Target IAT (one target)",
        copies: "Start from a copy",
        copyOf: "Copy of %@",
        copySuffix: "(copy)",
        yourTests: "Your tests",
        yourTestsFooter: "Write a test here, starting blank or from a copy, or import a definition or study file (JSON). Your tests stay on this device.",
        newTestTitle: "New test",
        editTestTitle: "Edit test",
        save: "Save",
        name: "Name",
        identifier: "Identifier",
        identifierFooter: "The identifier is written in every saved session. Lowercase letters, digits and hyphens.",
        identifierFixedFooter: "The identifier is written in every saved session, so it stays as it is. Change the version when you change a test you have already collected data with.",
        version: "Version",
        structure: "%1$d blocks, %2$d trials",
        editedLanguage: "Language being edited",
        languages: "Languages",
        categories: "Categories",
        categoriesFooter: "Targets are what the test is about; attributes are what they are sorted with, such as good and bad.",
        target: "Target",
        attribute: "Attribute",
        wordCount: "%d words",
        pictureCount: "%d pictures",
        pictures: "Pictures",
        picturesFooter: "Pictures are shown like the words, and are the same in every language. Each one is made to fit: at most 720 pixels on its longer side, and without the place and the time a camera writes into a photo.",
        addFromPhotos: "Add pictures from Photos",
        addFromFiles: "Add pictures from Files",
        addingPictures: "Adding the pictures…",
        unreadablePictures: "Pictures that could not be read: %d",
        noRoomForPictures: "There is no room for more pictures: those of a test may weigh 6 MB together. Pictures left out: %d",
        picture: "Picture",
        pictureNameFooter: "The name is what the data files show for this picture: now “%@”. Lowercase letters, digits and hyphens.",
        pictureNameRefused: "This name cannot be used: it is empty, or another picture or a word of the test has it. The picture is still called “%@”.",
        pictureDescription: "What it shows",
        pictureDescriptionFooter: "VoiceOver reads it in place of the picture. Optional.",
        noDescription: "No description",
        pictureFacts: "%1$d × %2$d pixels · %3$d KB · %4$@",
        removePicture: "Remove the picture",
        label: "Label",
        words: "Words",
        wordsFooter: "One word per line, or separated by commas. A list can be pasted.",
        positiveScore: "A positive score means",
        positiveScoreFooter: "The pairing that was easier when the score is above zero. Saved scores always point this way, whichever sides a session used.",
        texts: "Texts",
        startScreen: "Start screen",
        instructions: "Instructions",
        result: "Result",
        buttons: "Buttons and labels",
        file: "About the file",
        licence: "Licence",
        licencePlaceholder: "for example CC-BY-4.0",
        sources: "Sources and credits",
        sourcesFooter: "One per line: where the words and texts come from, and what to cite.",
        check: "Check",
        ready: "Nothing to fix: the test can be saved.",
        tryIt: "Try it",
        tryItFooter: "A short run in which every block shows each category once. Nothing is saved.",
        discardQuestion: "Discard your changes?",
        discard: "Discard changes",
        cannotSave: "The test could not be saved.",
        notReady: "There is still something to fix",
        defaultLanguage: "default",
        addLanguage: "Add the language",
        languageCode: "Code of a new language, such as fr",
        languagesFooter: "A new language starts as a copy of the default one, for you to translate. Participants get the language of their device when the test has it, and the default one otherwise.",
        removeLanguage: "Remove %@",
        languageExists: "The test already has %@.",
        description: "Description (optional)",
        testType: "Line above the name",
        askName: "Request for the participant's name",
        nameLabel: "Label of the name on the result page",
        unknownName: "Name shown when none was entered",
        startButton: "Start button",
        continueButton: "Continue button",
        leftButton: "Left button",
        rightButton: "Right button",
        orWord: "Word between two labels",
        block: "Block %1$d · %2$d trials",
        instructionsFooter: "Shown before each block, under the labels of its categories.",
        aboveScore: "Line above the score",
        beforeResultText: "Words before the result text",
        resultTexts: "Result texts",
        resultTextsFooter: "One for each range of the score, from the most positive to the most negative.",
        writeFromNames: "Write these from the category names",
        notValidText: "Message when the test is not valid",
        moreInfo: "Further information (optional)",
        edit: "Edit this test",
        shareFile: "Share the test file",
        shareStudy: "Share as a study file",
        shareStudyFooter: "A study file carries the test together with this device's research settings (show the score, first pairing), to set other devices up the same way.",
        noName: "The test has no name.",
        invalidID: "The identifier must be 1 to 64 lowercase letters, digits or hyphens, and start with a letter or digit.",
        idTaken: "Another test already has this identifier.",
        noVersion: "The version is empty.",
        noLabel: "%1$@ has no label.",
        noWords: "%1$@ has no words.",
        repeatedWord: "%1$@ lists “%2$@” twice.",
        sharedWord: "“%2$@” is in both %1$@ and %3$@.",
        noButtonText: "The start or the continue button has no text.",
        invalidLanguage: "“%1$@” is not a language code: use two or three lowercase letters, such as en or it.",
        pictureNamedAsWord: "The picture “%1$@” has the name of one of the words. Give the picture another name.")

    static let italian = EditorStrings(
        newTest: "Nuovo test…",
        standardTest: "IAT standard (due target)",
        singleTargetTest: "IAT a target singolo (un target)",
        copies: "Partire da una copia",
        copyOf: "Copia di %@",
        copySuffix: "(copia)",
        yourTests: "I vostri test",
        yourTestsFooter: "Scrivete un test qui, partendo da zero o da una copia, oppure importate un file di definizione o di studio (JSON). I vostri test restano su questo dispositivo.",
        newTestTitle: "Nuovo test",
        editTestTitle: "Modifica test",
        save: "Salva",
        name: "Nome",
        identifier: "Identificativo",
        identifierFooter: "L'identificativo viene scritto in ogni sessione salvata. Lettere minuscole, cifre e trattini.",
        identifierFixedFooter: "L'identificativo viene scritto in ogni sessione salvata, quindi resta com'è. Cambiate la versione quando modificate un test con cui avete già raccolto dati.",
        version: "Versione",
        structure: "%1$d blocchi, %2$d prove",
        editedLanguage: "Lingua in modifica",
        languages: "Lingue",
        categories: "Categorie",
        categoriesFooter: "I target sono ciò che il test studia; gli attributi sono ciò con cui vengono classificati, per esempio positivo e negativo.",
        target: "Target",
        attribute: "Attributo",
        wordCount: "%d parole",
        pictureCount: "%d immagini",
        pictures: "Immagini",
        picturesFooter: "Le immagini vengono mostrate come le parole, e sono le stesse in ogni lingua. Ognuna viene adattata: al massimo 720 pixel sul lato lungo, e senza il luogo e l'ora che una fotocamera scrive in una foto.",
        addFromPhotos: "Aggiungi immagini da Foto",
        addFromFiles: "Aggiungi immagini da File",
        addingPictures: "Aggiunta delle immagini…",
        unreadablePictures: "Immagini che non è stato possibile leggere: %d",
        noRoomForPictures: "Non c'è spazio per altre immagini: quelle di un test possono pesare 6 MB in tutto. Immagini lasciate fuori: %d",
        picture: "Immagine",
        pictureNameFooter: "Il nome è ciò che i file di dati mostrano per questa immagine: ora «%@». Lettere minuscole, cifre e trattini.",
        pictureNameRefused: "Questo nome non si può usare: è vuoto, oppure è già di un'altra immagine o di una parola del test. L'immagine si chiama ancora «%@».",
        pictureDescription: "Che cosa mostra",
        pictureDescriptionFooter: "VoiceOver lo legge al posto dell'immagine. Facoltativo.",
        noDescription: "Senza descrizione",
        pictureFacts: "%1$d × %2$d pixel · %3$d KB · %4$@",
        removePicture: "Rimuovi l'immagine",
        label: "Etichetta",
        words: "Parole",
        wordsFooter: "Una parola per riga, oppure separate da virgole. Si può incollare un elenco.",
        positiveScore: "Un punteggio positivo indica",
        positiveScoreFooter: "L'abbinamento più facile quando il punteggio è sopra lo zero. I punteggi salvati hanno sempre questo verso, qualunque lato abbia usato la sessione.",
        texts: "Testi",
        startScreen: "Schermata iniziale",
        instructions: "Istruzioni",
        result: "Risultato",
        buttons: "Bottoni ed etichette",
        file: "Informazioni sul file",
        licence: "Licenza",
        licencePlaceholder: "per esempio CC-BY-4.0",
        sources: "Fonti e riconoscimenti",
        sourcesFooter: "Una per riga: da dove vengono parole e testi, e che cosa citare.",
        check: "Controllo",
        ready: "Niente da correggere: il test può essere salvato.",
        tryIt: "Prova",
        tryItFooter: "Una prova breve in cui ogni blocco mostra ogni categoria una volta. Non viene salvato nulla.",
        discardQuestion: "Annullare le modifiche?",
        discard: "Annulla le modifiche",
        cannotSave: "Non è stato possibile salvare il test.",
        notReady: "C'è ancora qualcosa da correggere",
        defaultLanguage: "predefinita",
        addLanguage: "Aggiungi la lingua",
        languageCode: "Codice di una nuova lingua, per esempio fr",
        languagesFooter: "Una nuova lingua parte come copia di quella predefinita, da tradurre. I partecipanti vedono la lingua del loro dispositivo quando il test la prevede, altrimenti quella predefinita.",
        removeLanguage: "Rimuovi %@",
        languageExists: "Il test ha già %@.",
        description: "Descrizione (facoltativa)",
        testType: "Riga sopra il nome",
        askName: "Richiesta del nome del partecipante",
        nameLabel: "Etichetta del nome nella pagina del risultato",
        unknownName: "Nome mostrato quando non è stato inserito",
        startButton: "Bottone di inizio",
        continueButton: "Bottone per continuare",
        leftButton: "Bottone sinistro",
        rightButton: "Bottone destro",
        orWord: "Parola tra due etichette",
        block: "Blocco %1$d · %2$d prove",
        instructionsFooter: "Mostrate prima di ogni blocco, sotto le etichette delle sue categorie.",
        aboveScore: "Riga sopra il punteggio",
        beforeResultText: "Parole prima del testo del risultato",
        resultTexts: "Testi del risultato",
        resultTextsFooter: "Uno per ogni intervallo del punteggio, dal più positivo al più negativo.",
        writeFromNames: "Scrivili a partire dai nomi delle categorie",
        notValidText: "Messaggio quando la prova non è valida",
        moreInfo: "Ulteriori informazioni (facoltative)",
        edit: "Modifica questo test",
        shareFile: "Condividi il file del test",
        shareStudy: "Condividi come file di studio",
        shareStudyFooter: "Un file di studio contiene il test insieme alle impostazioni di ricerca di questo dispositivo (mostrare il punteggio, primo abbinamento), per configurare allo stesso modo altri dispositivi.",
        noName: "Il test non ha un nome.",
        invalidID: "L'identificativo deve avere da 1 a 64 lettere minuscole, cifre o trattini, e iniziare con una lettera o una cifra.",
        idTaken: "Un altro test ha già questo identificativo.",
        noVersion: "La versione è vuota.",
        noLabel: "%1$@ non ha un'etichetta.",
        noWords: "%1$@ non ha parole.",
        repeatedWord: "%1$@ contiene «%2$@» due volte.",
        sharedWord: "«%2$@» è sia in %1$@ sia in %3$@.",
        noButtonText: "Il bottone di inizio o quello per continuare non ha testo.",
        invalidLanguage: "«%1$@» non è un codice di lingua: servono due o tre lettere minuscole, come en o it.",
        pictureNamedAsWord: "L'immagine «%1$@» ha il nome di una delle parole. Date un altro nome all'immagine.")
}

extension EditorStrings {
    /// "Target 1", "Attribute 2": what a category is called before it has a label.
    func role(ofCategory index: Int, in definition: TestDefinition) -> String {
        let category = definition.categories[index]
        let sameRole = definition.categories.filter { $0.role == category.role }
        let word = category.role == .target ? target : attribute
        guard sameRole.count > 1 else { return word }
        let position = definition.categories[...index].filter { $0.role == category.role }.count
        return "\(word) \(position)"
    }

    /// A category by its label, or by its role while it has none.
    func name(ofCategory index: Int, in definition: TestDefinition, language: String) -> String {
        let label = (definition.categories[index].label[language] ?? "").trimmingCharacters(in: .whitespaces)
        return label.isEmpty ? role(ofCategory: index, in: definition) : label
    }

    /// An issue in words. The language is named when the test has more than one.
    func text(for issue: TestDraft.Issue, in definition: TestDefinition) -> String {
        func category(_ index: Int, _ language: String) -> String { name(ofCategory: index, in: definition, language: language) }
        func tagged(_ text: String, _ language: String) -> String {
            definition.languages.count > 1 ? "\(text) (\(language))" : text
        }
        switch issue {
        case let .noName(language): return tagged(noName, language)
        case .invalidID: return invalidID
        case .idTaken: return idTaken
        case .noVersion: return noVersion
        case let .noLabel(index, language):
            return tagged(String(format: noLabel, role(ofCategory: index, in: definition)), language)
        case let .noWords(index, language):
            return tagged(String(format: noWords, category(index, language)), language)
        case let .repeatedWord(word, index, language):
            return tagged(String(format: repeatedWord, category(index, language), word), language)
        case let .sharedWord(word, indices, language):
            return tagged(String(format: sharedWord, category(indices[0], language), word, category(indices[1], language)), language)
        case let .noButtonText(language): return tagged(noButtonText, language)
        case let .invalidLanguage(code): return String(format: invalidLanguage, code)
        case let .pictureNamedAsWord(name): return String(format: pictureNamedAsWord, name)
        }
    }

    /// The range of scores a result text is for, such as "0.35 to 0.65".
    static func scoreRange(band index: Int, thresholds: [Double]) -> String {
        func number(_ value: Double) -> String { String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), value) }
        let count = thresholds.count
        // Bands run from the most positive to the most negative; the middle one straddles zero.
        if index == 0 { return "D ≥ \(number(thresholds[count - 1]))" }
        if index == 2 * count { return "D < −\(number(thresholds[count - 1]))" }
        if index < count { return "\(number(thresholds[count - index - 1])) … \(number(thresholds[count - index]))" }
        if index == count { return "−\(number(thresholds[0])) … \(number(thresholds[0]))" }
        let mirrored = 2 * count - index
        return "−\(number(thresholds[count - mirrored])) … −\(number(thresholds[count - mirrored - 1]))"
    }
}
