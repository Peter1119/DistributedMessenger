//
//  ConversationView.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/26/25.
//

import SwiftUI

struct ConversationView: View {
    @ObservedObject var viewModel: ConversationViewModel
    @State private var messageText: String = ""

    init(viewModel: ConversationViewModel = ConversationViewModel()) {
        self.viewModel = viewModel
    }

    var body: some View {
        VStack {
            Spacer()

            MessageView(message: viewModel.oppenentMessage)

            MessageView(message: viewModel.myMessage)

            Spacer()

            HStack {
                TextField("메시지를 입력하세요", text: $messageText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                Button("전송") {
                    viewModel.sendMessage(messageText)
                    messageText = ""
                }
                .disabled(messageText.isEmpty)
            }
            .padding()
        }
        .padding()
    }
}

#Preview {
    ConversationView()
}
