import Foundation
import GRDB
import Testing
@testable import Viaduct

// Records store UUIDs as 16-byte blobs, so lookups must bind UUIDs, not uuidStrings.
@Suite("TunnelRepository")
struct TunnelRepositoryTests {
    private let repository: TunnelRepository
    private let tunnel = Tunnel(name: "test", host: "example.com")

    init() throws {
        let db = try DatabaseQueue()
        try runMigrations(db)
        repository = TunnelRepository(db: db)
        try repository.saveTunnel(tunnel)
    }

    @Test func fetchesSavedTunnelByID() throws {
        #expect(try repository.fetchTunnel(id: tunnel.id)?.name == "test")
    }

    @Test func deletesTunnelByID() throws {
        try repository.deleteTunnel(id: tunnel.id)
        #expect(try repository.fetchAllTunnels().isEmpty)
    }

    @Test func readsAndReplacesTags() throws {
        let tag = Tag(name: "work")
        try repository.saveTag(tag)
        try repository.setTags([tag.id], forTunnel: tunnel.id)
        #expect(try repository.fetchTags(forTunnel: tunnel.id) == [tag])
        #expect(try repository.fetchTagsByTunnel() == [tunnel.id: [tag]])
        try repository.setTags([], forTunnel: tunnel.id)
        #expect(try repository.fetchTags(forTunnel: tunnel.id).isEmpty)
    }

    @Test func fetchesEventsByTunnelID() throws {
        try repository.appendEvent(ConnectionEvent(tunnelID: tunnel.id, event: .connected))
        #expect(try repository.fetchRecentEvents(tunnelID: tunnel.id).count == 1)
    }

    @Test func capsEventLog() throws {
        for _ in 0..<510 {
            try repository.appendEvent(ConnectionEvent(tunnelID: tunnel.id, event: .connected))
        }
        #expect(try repository.fetchRecentEvents(tunnelID: tunnel.id, limit: 1000).count == 500)
    }
}
