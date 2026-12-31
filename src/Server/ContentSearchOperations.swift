import DetoursProcess
import Foundation

enum ServerContentSearchCodec {
    static func encode(_ events: [ContentSearchEvent]) throws -> Data {
        try JSONEncoder().encode(events)
    }
}

extension RPCHandler {
    static func streamContents(_ search: ContentSearchRequest, request: ServerRPCEnvelope, outputLock: NSLock,
                               pdfReady: @escaping @Sendable () -> Bool = { true }) throws {
        var events = [ContentSearchEvent]()
        var sequence: UInt32 = 0
        var disconnected = false
        var sentMatch = false
        func send(final: Bool) throws {
            let envelope = ServerRPCEnvelope(id: request.id, kind: .response, messageType: request.messageType,
                                             sequence: sequence, isFinal: final, payload: try ServerContentSearchCodec.encode(events))
            try write(envelope: envelope, outputLock: outputLock)
            sequence += 1
            events.removeAll(keepingCapacity: true)
        }
        try ContentSearchEngine.search(search, pdfReady: pdfReady) { event in
            events.append(event)
            let firstMatch = !sentMatch && event.match != nil
            if firstMatch { sentMatch = true }
            if firstMatch || events.count >= 50 || (event.match == nil && event.reason == nil) {
                do { try send(final: false) } catch {
                    disconnected = true
                    return false
                }
            }
            return true
        }
        if !disconnected { try send(final: true) }
    }
}
