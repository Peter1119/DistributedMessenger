//
//  MessengerActor.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/26/25.
//

import Foundation
import MultipeerConnectivity
import UIKit
import Distributed

// 단순한 Actor - 네트워크 관리는 별도 클래스에서
// 로컬 Actor - AsyncStream 관리
actor MessengerActor {
    
    private var messageStream: AsyncStream<MessageModel>.Continuation?
    private var networkManager: NetworkManager?
    private var distributedMessenger: RealDistributedMessengerActor?
    private var simpleDistributedMessenger: SimpleDistributedMessengerActor?
    private var wwdcMessenger: WWDCMessengerActor?
    private var actorSystem: LocalTestingDistributedActorSystem?

    func startListening() -> AsyncStream<MessageModel> {
        return AsyncStream { continuation in
            self.messageStream = continuation

            // NetworkManager 생성은 메인 스레드에서
            Task { @MainActor in
                let networkManager = NetworkManager { message in
                    Task {
                        await self.onMessageReceived(message)
                    }
                }
                await self.setNetworkManager(networkManager)

                // Actor System 생성
                let actorSystem = LocalTestingDistributedActorSystem()
                await self.setActorSystem(actorSystem)

                // WWDC 패턴의 Distributed Actor 생성
                let wwdcMessenger = await WWDCMessengerActor.createAndRegister(name: "로컬플레이어", system: actorSystem)
                await self.setWWDCMessenger(wwdcMessenger)

                // 기존 Actor들도 유지 (비교용)
                let realDistributed = RealDistributedMessengerActor(actorSystem: actorSystem)
                await self.setDistributedMessenger(realDistributed)

                let simpleDistributed = SimpleDistributedMessengerActor(actorSystem: actorSystem)
                await self.setSimpleDistributedMessenger(simpleDistributed) 
            }
        }
    }

    func setNetworkManager(_ manager: NetworkManager) {
        self.networkManager = manager
    }

    func setDistributedMessenger(_ messenger: RealDistributedMessengerActor) {
        self.distributedMessenger = messenger
    }

    func setSimpleDistributedMessenger(_ messenger: SimpleDistributedMessengerActor) {
        self.simpleDistributedMessenger = messenger
    }

    func setActorSystem(_ system: LocalTestingDistributedActorSystem) {
        self.actorSystem = system
    }

    func setWWDCMessenger(_ messenger: WWDCMessengerActor) {
        self.wwdcMessenger = messenger
    }

    func sendMessage(_ text: String) async {
        print("🤖 Actor: sendMessage 호출됨 - \(text)")

        // 1. 실제 네트워크 전송 (MultipeerConnectivity)
        await networkManager?.sendMessage(text)

        // 2. 실제 Distributed Actor로 전송
        if let distributed = distributedMessenger {
            do {
                let response = try await distributed.sendRealDistributedMessage(text)
                print("✅ 실제 분산 응답: \(response)")

                // 실제 분산 응답 UI에 표시
                onMessageReceived(MessageModel(sender: "진짜분산봇", text: response))
            } catch {
                print("❌ 실제 분산 전송 실패: \(error)")
            }
        }

        // 3. WWDC 패턴 Distributed Actor 테스트
        if let wwdcMessenger = wwdcMessenger {
            do {
                let response = try await wwdcMessenger.sendMessage(text, from: "사용자")
                print("✅ WWDC 분산 응답: \(response)")

                // WWDC 패턴 응답 UI에 표시
                onMessageReceived(MessageModel(sender: "WWDC봇", text: response))

                // 추가 테스트: 플레이어 정보 조회
                let playerInfo = try await wwdcMessenger.getPlayerInfo()
                print("📊 플레이어 정보: \(playerInfo)")

                // 메시지 목록 조회
                let messages = try await wwdcMessenger.getMessages()
                print("📋 저장된 메시지: \(messages)")

            } catch {
                print("❌ WWDC 분산 전송 실패: \(error)")
            }
        }

        // 4. 비교용 심플 Distributed Actor
        if let simpleDistributed = simpleDistributedMessenger {
            do {
                let response = try await simpleDistributed.sendDistributedMessage(text)
                print("✅ 심플 분산 응답: \(response)")

                // 비교용 응답
                onMessageReceived(MessageModel(sender: "심플분산봇", text: response))
            } catch {
                print("❌ 심플 분산 전송 실패: \(error)")
            }
        }

        // 4. Ping-Pong 테스트
        if let distributed = distributedMessenger {
            do {
                let pong = try await distributed.ping()
                print("✅ Ping-Pong 성공: \(pong)")
            } catch {
                print("❌ Ping-Pong 실패: \(error)")
            }
        }
    }

    private func onMessageReceived(_ message: MessageModel) {
        messageStream?.yield(message)
    }
}

// 메인 스레드에서 동작하는 네트워크 매니저
@MainActor
class NetworkManager: NSObject, ObservableObject {
    private let session: MCSession
    private let advertiser: MCNearbyServiceAdvertiser
    private let browser: MCNearbyServiceBrowser
    private let onMessageReceived: (MessageModel) -> Void

    init(onMessageReceived: @escaping (MessageModel) -> Void) {
        let peerID = MCPeerID(displayName: UIDevice.current.name)
        self.session = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .none)
        self.advertiser = MCNearbyServiceAdvertiser(peer: peerID, discoveryInfo: nil, serviceType: "messenger")
        self.browser = MCNearbyServiceBrowser(peer: peerID, serviceType: "messenger")
        self.onMessageReceived = onMessageReceived

        super.init()

        print("🌍 NetworkManager 초기화 - 내 ID: \(peerID.displayName)")

        session.delegate = self
        advertiser.delegate = self
        browser.delegate = self

        print("📡 Advertising 시작...")
        advertiser.startAdvertisingPeer()

        print("🔍 Browsing 시작...")
        browser.startBrowsingForPeers()
    }

    func sendMessage(_ text: String) {
        print("📤 실제 네트워크 전송 시도: \(text)")
        print("👥 연결된 기기 수: \(session.connectedPeers.count)")

        for peer in session.connectedPeers {
            print("👤 연결된 기기: \(peer.displayName)")
        }

        guard !session.connectedPeers.isEmpty else {
            print("⚠️ 연결된 기기가 없어서 전송 실패")
            return
        }

        let message = MessageModel(sender: session.myPeerID.displayName, text: text)
        if let data = try? JSONEncoder().encode(message) {
            do {
                try session.send(data, toPeers: session.connectedPeers, with: .reliable)
                print("✅ 네트워크 메시지 전송 성공")
            } catch {
                print("❌ 네트워크 메시지 전송 실패: \(error)")
            }
        }
    }
}

extension NetworkManager: MCSessionDelegate {
    nonisolated func session(
        _ session: MCSession,
        peer peerID: MCPeerID,
        didChange state: MCSessionState
    ) {
        let stateText = switch state {
        case .notConnected: "🔴 연결 안됨"
        case .connecting: "🟡 연결 중"
        case .connected: "🟢 연결됨"
        @unknown default: "❓ 알 수 없음"
        }
        print("👥 \(peerID.displayName) 상태 변경: \(stateText)")
    }

    nonisolated func session(
        _ session: MCSession,
        didReceive data: Data,
        fromPeer peerID: MCPeerID
    ) {
        print("📩 \(peerID.displayName)에서 데이터 수신: \(data.count) bytes")
        if let message = try? JSONDecoder().decode(MessageModel.self, from: data) {
            print("💬 메시지 디코딩 성공: \(message)")
            Task { @MainActor in
                self.onMessageReceived(message)
            }
        } else {
            print("❌ 메시지 디코딩 실패")
        }
    }

    nonisolated func session(
        _ session: MCSession,
        didReceive stream: InputStream,
        withName streamName: String,
        fromPeer peerID: MCPeerID
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didStartReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        with progress: Progress
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: Error?
    ) {}
}

extension NetworkManager: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        print("📨 \(peerID.displayName)에서 초대 받음")
        Task { @MainActor in
            print("✅ 초대 수락")
            invitationHandler(true, self.session)
        }
    }
}

extension NetworkManager: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        foundPeer peerID: MCPeerID,
        withDiscoveryInfo info: [String : String]?
    ) {
        print("🔍 기기 발견: \(peerID.displayName)")
        Task { @MainActor in
            print("📨 \(peerID.displayName)에게 초대 전송")
            browser.invitePeer(peerID, to: self.session, withContext: nil, timeout: 10)
        }
    }

    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        lostPeer peerID: MCPeerID
    ) {
        print("🚫 기기 연결 끔어짐: \(peerID.displayName)")
    }
}
