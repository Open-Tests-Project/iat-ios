//
//  AppStrings.swift
//  iat
//
//  Text of the app itself, in the languages of the test definition. The texts
//  of the test (instructions, labels, results) live in the definition JSON in
//  IATCore, so one language choice drives both.
//

import Foundation

struct AppStrings {
    struct Reference: Identifiable {
        let id: Int
        let text: String
    }

    var info: String
    var showInfo: String
    var licence: String
    var done: String
    var stopTest: String
    var stopTestQuestion: String
    /// Spoken by VoiceOver when the red X appears.
    var wrongSide: String
    /// "{fast} of {total} responses were faster than {limit} ms."
    var fastResponses: String
    /// What one IAT score can and cannot say.
    var caveat: String
    /// VoiceOver text of the score scale: {score}, {from}, {to}.
    var scaleDescription: String
    var about: [String]
    var howItWorksTitle: String
    var howItWorks: [String]
    var moreInfo: String
    var referencesTitle: String
    var openSource: String
    var feedback: String
    /// For someone who does not use GitHub.
    var contact: String
    /// The line at the end of the info page, beside the project's picture.
    var partOfProject: String

    /// Title and text of the licence alert. The warranty disclaimer is part of
    /// the MIT License, so it stays in English as the licence is written.
    let licenceAlertTitle = "EULA"
    let licenceAlertMessage = "THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."
    let ok = "OK"

    /// The articles the app is based on, in the order of the 1.x info page.
    static let references: [Reference] = [
        "Nosek, B. A., Banaji, M. R., & Greenwald, A. G. (2002). Harvesting implicit group attitudes and beliefs from a demonstration website. *Group Dynamics, 6*(1), 101–115.",
        "Greenwald, A. G., Nosek, B. A., & Banaji, M. R. (2003). Understanding and using the Implicit Association Test: I. An improved scoring algorithm. *Journal of Personality and Social Psychology, 85*, 197–216.",
        "Lane, K. A., Banaji, M. R., Nosek, B. A., & Greenwald, A. G. (2007). Understanding and using the Implicit Association Test: IV. What we know (so far) (pp. 59–102). In B. Wittenbrink & N. S. Schwarz (Eds.), *Implicit measures of attitudes: Procedures and controversies*. New York: Guilford Press.",
        "Nosek, B. A., Greenwald, A. G., & Banaji, M. R. (2007). The Implicit Association Test at age 7: A methodological and conceptual review (pp. 265–292). In J. A. Bargh (Ed.), *Automatic processes in social thinking and behavior*. Psychology Press.",
    ].enumerated().map { Reference(id: $0.offset, text: $0.element) }

    /// Fills the `{name}` placeholders of `template`.
    static func fill(_ template: String, _ values: [String: String]) -> String {
        values.reduce(template) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
    }

    static func `for`(_ language: String) -> AppStrings {
        language == "it" ? .italian : .english
    }

    static let english = AppStrings(
        info: "About the test",
        showInfo: "About the test",
        licence: "Licence",
        done: "Done",
        stopTest: "Stop the test",
        stopTestQuestion: "Stop the test? Your answers so far will be lost.",
        wrongSide: "Wrong side: press the other button",
        fastResponses: "{fast} of {total} responses were faster than {limit} ms.",
        caveat: "An IAT score describes this session only. Scores from the same person vary from one session to the next, so a single result is not a diagnosis and does not predict how anyone behaves.",
        scaleDescription: "Score {score}, on a scale from {from} to {to}.",
        about: [
            "The Implicit Association Test (IAT) is a procedure that detects automatic and unconscious associations between ideas, concepts and categories. It measures how strong and deep-rooted beliefs, attitudes and stereotypes may be.",
            "The Gender-Career IAT often reveals a relative link between family and women and between career and men.",
        ],
        howItWorksTitle: "How it works",
        howItWorks: [
            "You will see a series of words to sort into groups as quickly as you can, making as few mistakes as possible. You answer with the two buttons at the bottom of the screen.",
            "At the end of the test, which takes about 5 minutes, the app gives a brief interpretation of your result, based on your response times. This interpretation is a hypothesis and makes no claim to absolute validity.",
        ],
        moreInfo: "For further information, visit the [Project Implicit website](https://implicit.harvard.edu/implicit/).",
        referencesTitle: "The app is based on these articles",
        openSource: "This app is free and open-source software, released under the MIT License. Source code: [github.com/Open-Tests-Project/iat-ios](https://github.com/Open-Tests-Project/iat-ios).",
        feedback: "To report a bug or suggest an improvement, [open an issue](https://github.com/Open-Tests-Project/iat-ios/issues) or [a pull request](https://github.com/Open-Tests-Project/iat-ios/pulls) on GitHub.",
        contact: "If you do not use GitHub, write to [zsimolabs@gmail.com](mailto:zsimolabs@gmail.com).",
        partOfProject: "Part of the [Open Tests Project](https://github.com/Open-Tests-Project)"
    )

    static let italian = AppStrings(
        info: "Informazioni sul test",
        showInfo: "Informazioni sul test",
        licence: "Licenza",
        done: "Fine",
        stopTest: "Interrompi il test",
        stopTestQuestion: "Vuoi interrompere il test? Le risposte date finora andranno perse.",
        wrongSide: "Lato sbagliato: premi l'altro pulsante",
        fastResponses: "{fast} risposte su {total} sono state più veloci di {limit} ms.",
        caveat: "Un punteggio IAT descrive solo questa sessione. I punteggi della stessa persona variano da una sessione all'altra: un singolo risultato non è una diagnosi e non prevede il comportamento di nessuno.",
        scaleDescription: "Punteggio {score}, su una scala da {from} a {to}.",
        about: [
            "L'Implicit Association Test (IAT) è una procedura che rileva la forza associativa con la quale sono legati inconsciamente tra loro idee, concetti e categorie, fornendo una misura di quanto credenze, atteggiamenti e stereotipi possano essere più o meno forti e radicati.",
            "In questo caso, il Gender-Career IAT (IAT Genere-Lavoro) può rilevare l'eventuale presenza di uno stereotipo che lega maggiormente gli uomini con il lavoro e le donne con la famiglia.",
        ],
        howItWorksTitle: "Come funziona",
        howItWorks: [
            "Vengono presentate una serie di parole in sequenza che devono essere classificate in base al gruppo di appartenenza, il più velocemente possibile e cercando di non commettere errori. Si risponde con i due pulsanti nella parte bassa dello schermo.",
            "Al termine del test, che dura circa 5 minuti, verrà fornita una breve interpretazione dei risultati basata sui tempi di risposta. Tale interpretazione è una semplice ipotesi e non ha alcuna pretesa di validità assoluta.",
        ],
        moreInfo: "Per informazioni dettagliate si rimanda al [sito del Project Implicit](https://implicit.harvard.edu/implicit/).",
        referencesTitle: "L'app si basa su questi articoli",
        openSource: "Questa app è software libero e open source, rilasciato con licenza MIT. Codice sorgente: [github.com/Open-Tests-Project/iat-ios](https://github.com/Open-Tests-Project/iat-ios).",
        feedback: "Per segnalare un problema o suggerire un miglioramento, [apri una segnalazione](https://github.com/Open-Tests-Project/iat-ios/issues) o [una pull request](https://github.com/Open-Tests-Project/iat-ios/pulls) su GitHub.",
        contact: "Se non usi GitHub, scrivi a [zsimolabs@gmail.com](mailto:zsimolabs@gmail.com).",
        partOfProject: "Parte dell'[Open Tests Project](https://github.com/Open-Tests-Project)"
    )
}
