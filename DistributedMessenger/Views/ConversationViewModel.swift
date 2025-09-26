//
//  ConversationViewModel.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/26/25.
//

import Foundation

class ConversationViewModel: ObservableObject {
    @Published var oppenentMessage: MessageModel?
    @Published var myMessage: MessageModel?
    
    private let messageActor = MessengerActor()

    init() {
        print("📱 ConversationViewModel 초기화 시작")
        Task {
            for await message in await messageActor.startListening() {
                print("📩 메시지 수신: \(message)")
                await MainActor.run {
                    self.oppenentMessage = message
                }
            }
        }
    }

    func sendMessage(_ text: String) {
        print("📤 메시지 전송: \(text)")
        myMessage = MessageModel(sender: "나", text: text)

        Task {
            await messageActor.sendMessage(text)
        }
    }
}
