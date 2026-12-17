//
//  ResendTool.swift
//  proxlet-mcp
//
//  Created by Aji on 17/12/26
//  Copyright © 2026 Aji. Licensed under the GNU General Public License v3.0.
//

import Foundation
import ProxletCore

func resendFlow(_ a: Args) async throws -> String {
    let flow = try findFlow(try a.required("flow_id"))
    var headers: [String: String?] = [:]
    for (name, value) in a.raw["headers"]?.objectValue ?? [:] {
        guard value.isNull || value.stringValue != nil else { throw ToolError(message: "Header \(name) must be a string or null") }
        headers[name] = .some(value.stringValue)
    }
    guard let request = flow.resendRequest(method: a.str("method")?.uppercased(), url: a.str("url"), headers: headers, body: a.str("body")) else {
        throw ToolError(message: "Flow \(flow.id) can't be resent: it is a tunnel or WebSocket, or its request body is binary or over 1 MB "
                        + "(pass body to replace it)")
    }
    let state = SharedState.load()
    guard state.running else { throw ToolError(message: "Proxlet is not running; call open_proxlet first") }
    do {
        return try detail(try await Resend.send(request, port: state.port))
    } catch is DecodingError {
        throw ToolError(message: "The running Proxlet app didn't accept the resend; restart it so it matches this proxlet-mcp version")
    }
}
