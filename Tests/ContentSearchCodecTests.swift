import XCTest
@testable import Detours
@testable import DetoursProcess
@testable import detours_server

final class ContentSearchCodecTests: XCTestCase {
    func testMessageAndEventsRoundTrip() throws {
        let path = Data([47, 255, 97])
        let request = ContentSearchRequest(root: path, query: "Kündigung", includeHidden: true)
        let message = RPCMessage.searchContents(request)
        let encoded = try message.binaryEncoded()
        XCTAssertEqual(try RPCMessage(binaryEncoded: encoded), message)
        guard case .searchContents(let received) = try ServerRPCMessage(binaryEncoded: encoded) else {
            return XCTFail("Wrong request")
        }
        XCTAssertEqual(received, request)
        XCTAssertThrowsError(try ServerRPCMessage(binaryEncoded: encoded.dropLast()))
        XCTAssertThrowsError(try RPCMessage(binaryEncoded: encoded + Data([0])))
        var matcher = ContentMatcher(path: path, phrase: request.query)
        matcher.scan("Kündigung", position: "line 2")
        let batch = [ContentSearchEvent(match: matcher.result, searched: 1), .init(reason: .noText, searched: 1), .init(searched: 2)]
        let data = try ServerContentSearchCodec.encode(batch)
        XCTAssertEqual(try RemoteContentSearchCodec.decode(data), batch)
        XCTAssertThrowsError(try RemoteContentSearchCodec.decode(data.dropLast()))
        XCTAssertThrowsError(try RemoteContentSearchCodec.decode(ServerContentSearchCodec.encode([.init(searched: -1)])))
    }
}
