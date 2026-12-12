@testable import App
import LoungeCore
import XCTest

final class RoomTests: XCTestCase {
    let alice = PlayerProfile(playerId: PlayerID(rawValue: "alice"), displayName: "Alice")
    let bob = PlayerProfile(playerId: PlayerID(rawValue: "bob"), displayName: "Bob")
    let carol = PlayerProfile(playerId: PlayerID(rawValue: "carol"), displayName: "Carol")

    private func makeCore(seed: UInt64 = 42) -> RoomCore {
        RoomCore(host: alice, inviteToken: "invite", makeSeed: { seed })
    }

    private func startedCore() throws -> RoomCore {
        var core = makeCore()
        _ = try core.join(bob)
        let out = core.handle(.session(actionId: "start", action: .startMatch(ruleSet: UnoRuleSet())), from: alice.playerId)
        XCTAssertNil(out.first?.frame.error)
        XCTAssertEqual(core.session.phase, .playing)
        return core
    }

    private func json(_ frame: ServerFrame) throws -> String {
        String(decoding: try LiveCoding.encoder().encode(frame), as: UTF8.self)
    }

    // MARK: - Required

    func testWsFanoutIsolation() throws {
        let core = try startedCore()
        let aliceFrame = core.frame(for: alice.playerId)
        let bobFrame = core.frame(for: bob.playerId)
        let aliceJSON = try json(aliceFrame)
        let bobJSON = try json(bobFrame)

        let aliceCards = try XCTUnwrap(aliceFrame.game).privateView.hand.map(\.id)
        let bobCards = try XCTUnwrap(bobFrame.game).privateView.hand.map(\.id)
        XCTAssertFalse(aliceCards.isEmpty)
        XCTAssertFalse(bobCards.isEmpty)
        for id in bobCards {
            XCTAssertFalse(aliceJSON.contains("\"\(id)\""), "Alice's frame leaks Bob's card \(id)")
        }
        for id in aliceCards {
            XCTAssertFalse(bobJSON.contains("\"\(id)\""), "Bob's frame leaks Alice's card \(id)")
        }
        XCTAssertFalse(aliceJSON.contains("\"seed\""))
        XCTAssertFalse(bobJSON.contains("\"seed\""))
        XCTAssertFalse(aliceJSON.contains("\"drawPile\""))
        XCTAssertFalse(bobJSON.contains("\"drawPile\""))
    }

    func testRejectIllegalAction() throws {
        var core = try startedCore()
        let current = try XCTUnwrap(core.frame(for: alice.playerId).game?.publicView.currentPlayerId)
        let waiting = current == alice.playerId ? bob.playerId : alice.playerId
        let seqBefore = core.seq

        let out = core.handle(.uno(actionId: "a1", action: .draw), from: waiting)

        XCTAssertEqual(out.count, 1, "Only the sender hears about a rejection")
        XCTAssertEqual(out.first?.to, waiting)
        XCTAssertEqual(out.first?.frame.error?.actionId, "a1")
        XCTAssertEqual(out.first?.frame.error?.message, "It’s not your turn.")
        XCTAssertNil(out.first?.frame.ack)
        XCTAssertEqual(core.seq, seqBefore)
        XCTAssertEqual(out.first?.frame.seq, seqBefore)
    }

    // MARK: - Rules

    func testLegalMoveFansOutWithAckForSenderOnly() throws {
        var core = try startedCore()
        let current = try XCTUnwrap(core.frame(for: alice.playerId).game?.publicView.currentPlayerId)
        let seqBefore = core.seq

        let out = core.handle(.uno(actionId: "d1", action: .draw), from: current)

        XCTAssertEqual(Set(out.map(\.to)), [alice.playerId, bob.playerId])
        XCTAssertTrue(out.allSatisfy { $0.frame.seq == seqBefore + 1 && $0.frame.error == nil })
        XCTAssertEqual(out.first { $0.to == current }?.frame.ack, "d1")
        XCTAssertNil(out.first { $0.to != current }?.frame.ack)
    }

    func testOnlyHostCanStart() throws {
        var core = makeCore()
        _ = try core.join(bob)
        let out = core.handle(.session(actionId: "s", action: .startMatch(ruleSet: UnoRuleSet())), from: bob.playerId)
        XCTAssertEqual(out.first?.frame.error?.message, "Only the host can do that.")
        XCTAssertEqual(core.session.phase, .lobby)
        XCTAssertNil(core.uno)
    }

    func testStartNeedsTwoPlayers() {
        var core = makeCore()
        let out = core.handle(.session(actionId: "s", action: .startMatch(ruleSet: UnoRuleSet())), from: alice.playerId)
        XCTAssertNotNil(out.first?.frame.error)
        XCTAssertEqual(core.session.phase, .lobby)
    }

    func testNonMemberIsRejected() throws {
        var core = try startedCore()
        let out = core.handle(.uno(actionId: "x", action: .draw), from: carol.playerId)
        XCTAssertEqual(out.map(\.to), [carol.playerId])
        XCTAssertEqual(out.first?.frame.error?.message, "Join the session first.")
    }

    func testTableFull() throws {
        var core = makeCore()
        for i in 1..<RoomCore.maxSeats {
            _ = try core.join(PlayerProfile(playerId: PlayerID(rawValue: "p\(i)"), displayName: "P\(i)"))
        }
        XCTAssertThrowsError(try core.join(carol)) { XCTAssertEqual($0 as? RoomError, .tableFull) }
        // A member rejoining still works.
        XCTAssertNoThrow(try core.join(
            PlayerProfile(playerId: PlayerID(rawValue: "p1"), displayName: "Pat")
        ))
    }

    func testNameChangeFansOut() throws {
        var core = makeCore()
        _ = try core.join(bob)
        let out = core.handle(.session(actionId: "n", action: .changeName("Robert")), from: bob.playerId)
        XCTAssertEqual(out.count, 2)
        XCTAssertTrue(out.allSatisfy { $0.frame.session.members.contains { $0.displayName == "Robert" } })
        XCTAssertTrue(out.allSatisfy { $0.frame.events == [.displayNameChanged(playerId: bob.playerId, displayName: "Robert")] })
    }

    func testFinishedMatchGoesToResultsAndHostCanReturnToLobby() throws {
        var core = try startedCore()
        var guardCount = 0
        while core.session.phase == .playing, guardCount < 5_000 {
            guardCount += 1
            let current = try XCTUnwrap(core.frame(for: alice.playerId).game?.publicView.currentPlayerId)
            let legal = try XCTUnwrap(core.frame(for: current).game?.legalActions)
            let action = legal.first { if case .play = $0 { return true }; return false } ?? legal[0]
            let out = core.handle(.uno(actionId: "m\(guardCount)", action: action), from: current)
            XCTAssertNil(out.first?.frame.error)
        }
        XCTAssertEqual(core.session.phase, .results)
        XCTAssertEqual(core.session.matchCount, 1)

        _ = core.handle(.session(actionId: "b", action: .backToLobby), from: alice.playerId)
        XCTAssertEqual(core.session.phase, .lobby)
    }

    // MARK: - Live room

    func testRoomDeliversOnlyToEachPlayersSockets() async throws {
        var core = makeCore()
        _ = try core.join(bob)
        let room = Room(core: core, hostGrace: .seconds(60))
        let aliceSink = RecordingSink()
        let bobSink = RecordingSink()
        await room.connect(alice.playerId, sink: aliceSink)
        await room.connect(bob.playerId, sink: bobSink)

        await room.handle(.session(actionId: "s", action: .startMatch(ruleSet: UnoRuleSet())), from: alice.playerId)

        let aliceFrames = await aliceSink.frames
        let bobFrames = await bobSink.frames
        let aliceLast = try XCTUnwrap(aliceFrames.last)
        let bobLast = try XCTUnwrap(bobFrames.last)
        XCTAssertEqual(aliceLast.seq, bobLast.seq)
        XCTAssertEqual(aliceLast.ack, "s")
        XCTAssertNil(bobLast.ack)
        XCTAssertNotEqual(aliceLast.game?.privateView.hand, bobLast.game?.privateView.hand)
        XCTAssertEqual(aliceLast.game?.privateView.playerId, alice.playerId)
        XCTAssertEqual(bobLast.game?.privateView.playerId, bob.playerId)
    }

    func testHostTransfersAfterGrace() async throws {
        var core = makeCore()
        _ = try core.join(bob)
        let room = Room(core: core, hostGrace: .milliseconds(50))
        let aliceSink = RecordingSink()
        let bobSink = RecordingSink()
        await room.connect(alice.playerId, sink: aliceSink)
        await room.connect(bob.playerId, sink: bobSink)

        await room.disconnect(alice.playerId, sink: aliceSink)
        try await Task.sleep(for: .milliseconds(300))

        let session = await room.session
        XCTAssertEqual(session.hostId, bob.playerId)
        let bobFrames = await bobSink.frames
        XCTAssertTrue(bobFrames.last?.events.contains(.hostTransferred(newHostId: bob.playerId)) ?? false)
    }

    func testHostReturningInsideGraceKeepsHosting() async throws {
        var core = makeCore()
        _ = try core.join(bob)
        let room = Room(core: core, hostGrace: .milliseconds(150))
        let aliceSink = RecordingSink()
        await room.connect(alice.playerId, sink: aliceSink)
        await room.connect(bob.playerId, sink: RecordingSink())

        await room.disconnect(alice.playerId, sink: aliceSink)
        await room.connect(alice.playerId, sink: RecordingSink())
        try await Task.sleep(for: .milliseconds(300))

        let session = await room.session
        XCTAssertEqual(session.hostId, alice.playerId)
    }

    func testPushSkippedWhenThePlayerIsConnected() async throws {
        var core = try startedCore()
        let current = try XCTUnwrap(core.frame(for: alice.playerId).game?.publicView.currentPlayerId)
        let push = RecordingPush()
        let room = Room(core: core, hostGrace: .seconds(30), push: push)
        await room.connect(alice.playerId, sink: RecordingSink())
        await room.connect(bob.playerId, sink: RecordingSink())

        await room.handle(.uno(actionId: "d", action: .draw), from: current)

        let nudged = await push.players
        XCTAssertTrue(nudged.isEmpty)
    }

    func testPushWhenTurnChangesToAPlayerWithNoSocket() async throws {
        var core = try startedCore()
        let current = try XCTUnwrap(core.frame(for: alice.playerId).game?.publicView.currentPlayerId)
        let waiting = current == alice.playerId ? bob.playerId : alice.playerId
        let push = RecordingPush()
        let room = Room(core: core, hostGrace: .seconds(30), push: push)
        await room.connect(current, sink: RecordingSink())

        await room.handle(.uno(actionId: "d", action: .draw), from: current)

        let nudged = await push.players
        XCTAssertEqual(nudged, [waiting])
    }

    func testSecondSocketKeepsPlayerConnected() async throws {
        let room = Room(core: makeCore(), hostGrace: .seconds(60))
        let phone = RecordingSink()
        let extensionSocket = RecordingSink()
        await room.connect(alice.playerId, sink: phone)
        await room.connect(alice.playerId, sink: extensionSocket)
        await room.disconnect(alice.playerId, sink: phone)

        let session = await room.session
        XCTAssertEqual(session.members.first?.isConnected, true)
    }
}

actor RecordingSinkStore {
    var frames: [ServerFrame] = []
    func append(_ frame: ServerFrame) { frames.append(frame) }
}

actor RecordingPush: TurnPushing {
    private(set) var players: [PlayerID] = []

    func yourTurn(playerId: PlayerID, sessionId: SessionID) async {
        players.append(playerId)
    }
}

final class RecordingSink: FrameSink {
    private let store = RecordingSinkStore()
    var frames: [ServerFrame] {
        get async { await store.frames }
    }

    func send(_ frame: ServerFrame) async {
        await store.append(frame)
    }
}

extension PlayerProfile {
    func renamed(_ name: String) -> PlayerProfile {
        var copy = self
        copy.displayName = name
        return copy
    }
}
