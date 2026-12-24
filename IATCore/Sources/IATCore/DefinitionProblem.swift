import Foundation

/// One thing that keeps a test file from being used: a code, where it is, and
/// a sentence for the researcher who wrote the file.
///
/// The codes and the places are shared with the project's other apps, which
/// refuse the same files for the same reasons (`iat/cases` of the shared
/// repository). The sentence is this package's own, and in English.
public struct DefinitionProblem: Equatable, Sendable, CustomStringConvertible {
    public enum Code: String, CaseIterable, Sendable {
        case invalidID, missingVersion
        case wrongCategories, repeatedCategory, invalidCategoryID
        case noTexts, defaultLanguageWithoutTexts, missingName, invalidLanguage
        case missingLabel, noStimuli, emptyStimulus, repeatedStimulus, sharedStimulus
        case picturesNeedVersion2, invalidPictureName, invalidPicture, pictureTooLarge
        case unknownPicture, unusedPicture, repeatedPicture, sharedPicture, pictureNamedAsWord
        /// The bytes follow the format, but the device cannot draw the picture.
        case unreadablePicture
        case wrongInstructionCount, wrongInterpretationCount, missingTitleOrButtons
        case invalidReference
        case noBlocks, invalidSides, singleTargetSlots, singleTargetNeedsAttributes
        case proportionsNotAllowed, invalidProportions, unevenMiniBlocks, unevenTrials, tooManyTrials
        case unknownScoringMethod, invalidThresholds, invalidLatencyLimits, invalidDropBelow
        case invalidFastProportion, invalidInterTrialInterval
        case noScoringPairs, invalidScoringPair, scoredBlockNotCombined, pairingNotReversed
        case mixedFirstPairings, blockScoredTwice
        /// A study file whose definition is of another format or version.
        case studyDefinitionFormat
        /// The id belongs to a test the app does not let a file replace.
        case reservedID
    }

    public var code: Code

    // Where the problem is. Each code fills the same ones every time; the rest are nil.

    /// The block, counted from 1.
    public var block: Int?
    /// The id of the category.
    public var category: String?
    /// The ids of the two categories that share a stimulus or a picture, in the file's order.
    public var categories: [String]?
    public var language: String?
    public var stimulus: String?
    /// The two blocks of a scoring pair, counted from 1.
    public var pair: [Int]?
    /// The id of the test, for `reservedID`.
    public var id: String?
    /// The name of the picture.
    public var picture: String?

    /// The problem in plain words.
    public var message: String

    public init(_ code: Code, block: Int? = nil, category: String? = nil, categories: [String]? = nil,
                language: String? = nil, stimulus: String? = nil, pair: [Int]? = nil, id: String? = nil,
                picture: String? = nil, message: String) {
        self.code = code
        self.block = block
        self.category = category
        self.categories = categories
        self.language = language
        self.stimulus = stimulus
        self.pair = pair
        self.id = id
        self.picture = picture
        self.message = message
    }

    public var description: String { message }
}
