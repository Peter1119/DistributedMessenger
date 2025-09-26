//
//  Message.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/26/25.
//

import Foundation

struct MessageModel: Codable, Equatable {
    let sender: String
    let text: String
}
