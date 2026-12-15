import XCTest
import SwiftTreeSitter
import TreeSitterMccs

final class TreeSitterMccsTests: XCTestCase {
    func testCanLoadGrammar() throws {
        let parser = Parser()
        let language = Language(language: tree_sitter_mccs())
        XCTAssertNoThrow(try parser.setLanguage(language),
                         "Error loading ddcutil MCCS grammar")
    }
}
