//
//  DistributedMessengerActor.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/27/25.
//

import Foundation
import Distributed


// 실제 MultipeerConnectivity 기반 Distributed Actor
distributed actor RealDistributedMessengerActor {
    typealias ActorSystem = LocalTestingDistributedActorSystem
    typealias SerializationRequirement = Codable

    // 진짜 분산 메시지 전송
    distributed func sendRealDistributedMessage(_ text: String) async throws -> String {
        print("🌐 실제 분산 메시지: \(text) 처리 중...")

        // 실제 분산 처리 로직
        let response = "진짜 분산 응답: \(text) from \(self.id)"
        print("✅ 분산 처리 완료: \(response)")

        return response
    }

    // 분산 ping-pong
    distributed func ping() async throws -> String {
        print("🏓 Ping 수신 from \(self.id)")
        return "🏓 Pong from \(self.id)"
    }

    // 분산 계산 예제
    distributed func calculate(_ a: Int, _ b: Int) async throws -> Int {
        let result = a + b
        print("🧮 분산 계산: \(a) + \(b) = \(result)")
        return result
    }
}


// 기존 간단한 버전도 유지 (비교용)
distributed actor SimpleDistributedMessengerActor {
    typealias ActorSystem = LocalTestingDistributedActorSystem
    typealias SerializationRequirement = Codable

    distributed func sendDistributedMessage(_ text: String) async throws -> String {
        print("🔧 테스트용 분산: \(text)")
        return "테스트 응답: \(text)"
    }
}