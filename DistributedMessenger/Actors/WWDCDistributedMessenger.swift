//
//  WWDCDistributedMessenger.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/28/25.
//

import Foundation
import Distributed

// WWDC 패턴을 따른 간단한 Distributed Actor
distributed actor WWDCMessengerActor {
    typealias ActorSystem = LocalTestingDistributedActorSystem
    typealias SerializationRequirement = Codable

    // 메시지 상태
    private var receivedMessages: [String] = []
    private var playerName: String

    init(name: String, actorSystem: ActorSystem) {
        self.playerName = name
        self.actorSystem = actorSystem
        print("🎭 WWDCMessengerActor 생성: \(name)")
    }

    // 분산 메시지 전송
    distributed func sendMessage(_ text: String, from sender: String) async throws -> String {
        let message = "\(sender): \(text)"
        receivedMessages.append(message)
        print("📨 메시지 수신: \(message)")

        // 응답 메시지 생성
        let response = "\(playerName)이 응답: \(text)에 대한 답변"
        print("📤 응답 전송: \(response)")
        return response
    }

    // 현재 메시지 목록 조회
    distributed func getMessages() async throws -> [String] {
        print("📋 메시지 목록 조회: \(receivedMessages.count)개")
        return receivedMessages
    }

    // 간단한 ping-pong 테스트
    distributed func ping() async throws -> String {
        print("🏓 Ping 수신 from \(playerName)")
        return "🏓 Pong from \(playerName)"
    }

    // 플레이어 정보 조회
    distributed func getPlayerInfo() async throws -> String {
        return "Player: \(playerName), Messages: \(receivedMessages.count)"
    }
}

// Receptionist 패턴을 위한 등록 헬퍼
extension WWDCMessengerActor {
    static func createAndRegister(name: String, system: LocalTestingDistributedActorSystem) async -> WWDCMessengerActor {
        let actor = WWDCMessengerActor(name: name, actorSystem: system)
        print("✅ Actor 등록 완료: \(name)")
        return actor
    }
}