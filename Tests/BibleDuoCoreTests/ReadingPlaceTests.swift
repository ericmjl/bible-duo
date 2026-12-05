import Foundation
import Testing

@testable import BibleDuoCore

@Test func openingPlaceUsesTheFirstBlock() {
  let book = Book(
    id: "RUT",
    name: "Ruth",
    title: "The Book of Ruth",
    blocks: [
      Block(
        id: "RUT.0001",
        kind: .heading,
        text: "Ruth",
        level: 1,
        ref: VerseRef(chapter: 0, verse: 0)
      )
    ]
  )
  let place = ReadingPlace.opening(of: book)
  #expect(place.bookID == "RUT")
  #expect(place.blockID == "RUT.0001")
  #expect(place.fraction == 0)
}

@Test func fractionClampsToTheBlock() {
  #expect(ReadingPlace(bookID: "RUT", blockID: "RUT.0003", fraction: 1.4).fraction == 1)
  #expect(ReadingPlace(bookID: "RUT", blockID: "RUT.0003", fraction: -0.2).fraction == 0)
  #expect(ReadingPlace(bookID: "RUT", blockID: "RUT.0003", fraction: .nan).fraction == 0)
  #expect(ReadingPlace(bookID: "RUT", blockID: "RUT.0003", fraction: .infinity).fraction == 0)
}

@Test func placeRoundTripsAsABlockAnchor() throws {
  let place = ReadingPlace(bookID: "RUT", blockID: "RUT.0003", fraction: 0.25)
  let data = try JSONEncoder().encode(place)
  let decoded = try JSONDecoder().decode(ReadingPlace.self, from: data)
  #expect(decoded == place)

  let raw = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
  #expect(Set(raw.keys) == ["bookID", "blockID", "fraction"])
}

@Test func decodedFractionClamps() throws {
  let data = Data(#"{"bookID":"RUT","blockID":"RUT.0003","fraction":4}"#.utf8)
  let place = try JSONDecoder().decode(ReadingPlace.self, from: data)
  #expect(place.fraction == 1)
}
