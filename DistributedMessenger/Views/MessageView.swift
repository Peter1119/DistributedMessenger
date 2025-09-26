//
//  MessageView.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/26/25.
//

import SwiftUI

struct MessageView: View {
    var message: MessageModel?

    var body: some View {
        if let message = message {
            VStack(alignment: .leading, spacing: 4) {
                Text("보내는 사람: \(message.sender)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(message.text)
                    .padding(8)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
            }
        } else {
            Text("메시지가 없습니다")
                .foregroundColor(.gray)
                .font(.caption)
        }
    }
}

#Preview {
    MessageView(message: MessageModel(sender: "홍길동", text: "이런 메세지가 오겠지요"))
}
