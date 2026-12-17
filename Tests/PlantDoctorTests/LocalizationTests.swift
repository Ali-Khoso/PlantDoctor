import Foundation
import Testing
@testable import PlantDoctor

struct LocalizationTests {
    @Test func urduStringsAreBundled() throws {
        let path = try #require(Bundle.main.path(forResource: "ur", ofType: "lproj"))
        let urdu = try #require(Bundle(path: path))
        for key in ["Scan", "History", "Library", "Settings", "Not sure", "This is an AI estimate, not a professional diagnosis."] {
            let text = urdu.localizedString(forKey: key, value: nil, table: nil)
            #expect(text != key, "\(key) has no Urdu text")
        }
    }

    @Test func languageChoosesLocaleAndContent() {
        #expect(AppLanguage.urdu.isUrdu && AppLanguage.urdu.locale?.identifier == "ur")
        #expect(!AppLanguage.english.isUrdu && AppLanguage.english.locale?.identifier == "en")
        #expect(AppLanguage.system.locale == nil)
        #expect(Localized(en: "a", ur: "b")[.urdu] == "b")
    }
}
