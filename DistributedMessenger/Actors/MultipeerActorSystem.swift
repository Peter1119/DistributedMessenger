//
//  MultipeerActorSystem.swift
//  DistributedMessenger
//
//  Created by 홍석현 on 9/27/25.
//

import Foundation
import Distributed
import MultipeerConnectivity

//final class MultipeerActorSystem: DistributedActorSystem {
//
//
//    typealias ActorID = MCPeerID
//    typealias SerializationRequirement = Codable
//    private let networkManager: NetworkManager
//    
//    init(networkManager: NetworkManager) {
//        self.networkManager = networkManager
//    }
//    
//    func resolve<Act>(id: MCPeerID, as actorType: Act.Type) throws -> Act? where Act : DistributedActor, MCPeerID == Act.ID {
//        <#code#>
//    }
//    
//    func remoteCall<Act, Err, Res>(on actor: Act, target: RemoteCallTarget, invocation: inout InvocationEncoder, throwing: Err.Type, returning: Res.Type) async throws -> Res where Act: DistributedActor, Act.ID == ActorID, Err: Error, Res: SerializationRequirement {
//        <#code#>
//    }
//    
//    
//    typealias InvocationEncoder = <#type#>
//    
//    typealias InvocationDecoder = <#type#>
//    
//    typealias ResultHandler = <#type#>
//    
//    func assignID<Act>(_ actorType: Act.Type) -> MCPeerID where Act : DistributedActor, MCPeerID == Act.ID {
//        <#code#>
//    }
//    
//    func actorReady<Act>(_ actor: Act) where Act : DistributedActor, MCPeerID == Act.ID {
//        <#code#>
//    }
//    
//    func resignID(_ id: MCPeerID) {
//        <#code#>
//    }
//    
//}
