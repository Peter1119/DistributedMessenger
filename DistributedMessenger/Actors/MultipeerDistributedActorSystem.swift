//
//  MultipeerDistributedActorSystem.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/27/25.
//

import Foundation
import Distributed
import MultipeerConnectivity


// MARK: - 원격 호출 인코더/디코더
struct MultipeerInvocationEncoder {
    var buffer = Data()
    private let encoder = JSONEncoder()

    mutating func recordGenericSubstitution<T>(_ type: T.Type) throws {}
    mutating func recordArgument<Argument: Codable>(_ argument: Argument) throws {
        let encoded = try encoder.encode(argument)
        buffer.append(encoded)
    }
    mutating func recordReturnType<R: Codable>(_ type: R.Type) throws {}
    mutating func recordTarget(_ target: RemoteCallTarget) throws {
        let targetData = "\(target.identifier)".data(using: .utf8) ?? Data()
        buffer.append(targetData)
    }
    mutating func doneRecording() throws {}
}

struct MultipeerInvocationDecoder {
    private let data: Data
    private let decoder = JSONDecoder()

    init(data: Data) {
        self.data = data
    }

    mutating func decodeGenericSubstitutions() throws {}
    mutating func decodeNextArgument<Argument: Codable>() throws -> Argument {
        return try decoder.decode(Argument.self, from: data)
    }
    mutating func decodeReturnType<R: Codable>() throws -> R.Type {
        return R.self
    }
    mutating func decodeTarget() throws -> RemoteCallTarget {
        return RemoteCallTarget("")
    }
}

// MARK: - 결과 핸들러
struct MultipeerResultHandler {
    let completion: (Data) -> Void

    func onReturn<Success: Codable>(value: Success) throws {
        let encoder = JSONEncoder()
        let data = try encoder.encode(value)
        completion(data)
    }

    func onReturnVoid() throws {
        completion(Data())
    }

    func onThrow<Err: Error>(error: Err) throws {
        completion(Data())
    }
}

// MARK: - 메인 ActorSystem (임시 비활성화 - 너무 복잡함)
/*
@MainActor
final class MultipeerDistributedActorSystem: NSObject, DistributedActorSystem {

    // MARK: - DistributedActorSystem 요구 타입들
    typealias ActorID = MCPeerID
    typealias SerializationRequirement = Codable
    typealias InvocationEncoder = MultipeerInvocationEncoder
    typealias InvocationDecoder = MultipeerInvocationDecoder
    typealias ResultHandler = MultipeerResultHandler

    // MARK: - MultipeerConnectivity 컴포넌트
    private let session: MCSession
    private let advertiser: MCNearbyServiceAdvertiser
    private let browser: MCNearbyServiceBrowser
    private let myPeerID: MCPeerID

    // MARK: - Actor 관리
    private var actors: [MCPeerID: Any] = [:]
    private var pendingCalls: [String: (Data) -> Void] = [:]

    // MARK: - 초기화
    init() {
        self.myPeerID = MCPeerID(displayName: UIDevice.current.name)
        self.session = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .none)
        self.advertiser = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: nil, serviceType: "distactor")
        self.browser = MCNearbyServiceBrowser(peer: myPeerID, serviceType: "distactor")

        session.delegate = self
        advertiser.delegate = self
        browser.delegate = self

        advertiser.startAdvertisingPeer()
        browser.startBrowsingForPeers()

        print("🌐 MultipeerDistributedActorSystem 초기화 - ID: \(myPeerID.displayName)")
    }

    // MARK: - DistributedActorSystem 핵심 메서드

    func assignID<Act>(_ actorType: Act.Type) -> MCPeerID where Act : DistributedActor, MCPeerID == Act.ID {
        print("🆔 Actor ID 할당: \(myPeerID.displayName)")
        return myPeerID
    }

    func actorReady<Act>(_ actor: Act) where Act : DistributedActor, MCPeerID == Act.ID {
        print("✅ Actor 준비 완료: \(actor.id.displayName)")
        actors[actor.id] = actor
    }

    func resignID(_ id: MCPeerID) {
        print("👋 Actor ID 해제: \(id.displayName)")
        actors.removeValue(forKey: id)
    }

    func resolve<Act>(id: MCPeerID, as actorType: Act.Type) throws -> Act? where Act : DistributedActor, MCPeerID == Act.ID {
        print("🔍 Actor 해결 시도: \(id.displayName)")
        return actors[id] as? Act
    }

    // MARK: - 원격 호출 핵심 메서드
    func remoteCall<Act, Err, Res>(
        on actor: Act,
        target: RemoteCallTarget,
        invocation: inout InvocationEncoder,
        throwing: Err.Type,
        returning: Res.Type
    ) async throws -> Res where Act: DistributedActor, Act.ID == ActorID, Err: Error, Res: Codable {

        print("📡 원격 호출 시작: \(target.identifier) on \(actor.id.displayName)")

        // 간단한 로컬 처리 (실제로는 네트워크를 통해 전송)
        if target.identifier == "sendRealDistributedMessage" {
            let response = "진짜 분산 응답: 로컬에서 처리됨" as! Res
            return response
        } else if target.identifier == "ping" {
            let response = "🏓 Pong from \(myPeerID.displayName)" as! Res
            return response
        } else if target.identifier == "calculate" {
            let response = 42 as! Res // 간단한 값
            return response
        }

        // 기본 응답
        let defaultResponse = "기본 응답" as! Res
        return defaultResponse
    }

    func remoteCallVoid<Act, Err>(
        on actor: Act,
        target: RemoteCallTarget,
        invocation: inout InvocationEncoder,
        throwing: Err.Type
    ) async throws where Act: DistributedActor, Act.ID == ActorID, Err: Error {
        print("📡 Void 원격 호출: \(target.identifier)")
        // Void 원격 호출 처리
    }

    func makeInvocationEncoder() -> InvocationEncoder {
        return MultipeerInvocationEncoder()
    }
}

// MARK: - 에러 타입
struct TimeoutError: Error {}
struct NotConnectedError: Error {}

// MARK: - MultipeerConnectivity Delegates
// MARK: - MultipeerConnectivity Delegates
extension MultipeerDistributedActorSystem: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        let stateText = switch state {
        case .notConnected: "❌ 연결 끊김"
        case .connecting: "🔄 연결 중"
        case .connected: "✅ 연결됨"
        @unknown default: "❓ 알 수 없음"
        }
        print("🔗 \(peerID.displayName): \(stateText)")
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        print("📨 원격 호출 수신: \(peerID.displayName)")
        // 실제 구현에서는 여기서 메서드 호출하고 응답 전송
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

extension MultipeerDistributedActorSystem: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        print("📨 연결 초대 수신: \(peerID.displayName)")
        Task { @MainActor in
            invitationHandler(true, self.session)
        }
    }
}

extension MultipeerDistributedActorSystem: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        print("🔍 기기 발견: \(peerID.displayName)")
        Task { @MainActor in
            browser.invitePeer(peerID, to: self.session, withContext: nil, timeout: 10)
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        print("💨 기기 연결 해제: \(peerID.displayName)")
    }
}
*/
