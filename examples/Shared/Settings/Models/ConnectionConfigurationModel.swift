//
//  ConnectionConfigurationModel.swift
//

import Foundation
import SMIClientUI

struct ConnectionConfigurationModel: Codable {
    var domain: String
    var organizationId: String
    var developerName: String
    var channelAddressIdentifier: String?
    var conversationId: String?
    var authorizationMode: AuthorizationMode? = .unAuth
    var usePassthrough: Bool? = false
    var enableAttachmentUI: Bool = true
    var enableTranscriptUI: Bool = true
    var useProgressIndicatorForAgents: Bool = true
    var useHumanAgentAvatar: Bool = false
    var enableEndSessionUI: Bool = true
    var URLDisplayMode: String = UrlDisplayMode.inlineBrowser.rawValue
    var useSSL: Bool = true
    var useMessagingChannel: Bool = false
}
