import Crypto
import Foundation
import LoungeCore
import NIOCore
import Vapor

struct APNSCredentials: Equatable, Sendable {
    var keyID: String
    var teamID: String
    var bundleID: String
    var pem: String
    var sandbox: Bool
}

enum APNSConfig {
    /// Reads APNs settings from the environment. Does not search the disk for a key unless `APNS_KEY_PATH` is set.
    static func load(
        environment: (String) -> String?,
        readFile: (String) throws -> String = { try String(contentsOfFile: $0, encoding: .utf8) }
    ) -> APNSCredentials? {
        func value(_ key: String) -> String? {
            let raw = environment(key)?.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let raw, !raw.isEmpty else { return nil }
            return raw
        }
        guard let keyID = value("APNS_KEY_ID"),
              let teamID = value("APNS_TEAM_ID"),
              let bundleID = value("APNS_BUNDLE_ID") else {
            return nil
        }
        let pem: String
        if let inline = value("APNS_KEY") {
            pem = inline.replacingOccurrences(of: "\\n", with: "\n")
        } else if let path = value("APNS_KEY_PATH") {
            guard let file = try? readFile(path) else { return nil }
            pem = file
        } else {
            return nil
        }
        guard pem.contains("PRIVATE KEY") else { return nil }
        let name = value("APNS_ENVIRONMENT")?.lowercased()
        let sandbox = name != "production"
        return APNSCredentials(keyID: keyID, teamID: teamID, bundleID: bundleID, pem: pem, sandbox: sandbox)
    }
}

enum APNSJWT {
    static func token(credentials: APNSCredentials, issuedAt: Date) throws -> String {
        let header = try JSONEncoder().encode(Header(kid: credentials.keyID))
        let claims = try JSONEncoder().encode(Claims(iss: credentials.teamID, iat: Int(issuedAt.timeIntervalSince1970)))
        let signingInput = base64url(header) + "." + base64url(claims)
        let key = try P256.Signing.PrivateKey(pemRepresentation: credentials.pem)
        let signature = try key.signature(for: Data(signingInput.utf8))
        return signingInput + "." + base64url(signature.rawRepresentation)
    }

    private struct Header: Encodable {
        var alg = "ES256"
        var kid: String
    }

    private struct Claims: Encodable {
        var iss: String
        var iat: Int
    }

    private static func base64url(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

/// Sends a plain alert when credentials exist. With no key configured, each call returns without contacting Apple.
actor APNSTurnPush: TurnPushing {
    private let http: any Client
    private let logger: Logger
    private let registry: PlayerRegistry
    private let credentials: APNSCredentials?
    private var cachedJWT: (token: String, issuedAt: Date)?

    init(http: any Client, logger: Logger, registry: PlayerRegistry, credentials: APNSCredentials?) {
        self.http = http
        self.logger = logger
        self.registry = registry
        self.credentials = credentials
    }

    func yourTurn(playerId: PlayerID, sessionId: LoungeCore.SessionID) async {
        guard let credentials else { return }
        guard let deviceToken = await registry.deviceToken(for: playerId) else {
            logger.debug("No device token; skipping your-turn push")
            return
        }
        let body: Data
        let jwt: String
        do {
            body = try YourTurnPayload.data(sessionId: sessionId)
            jwt = try cachedToken(credentials)
        } catch {
            logger.warning("APNs key could not be used; skipping your-turn push")
            return
        }
        let host = credentials.sandbox ? "api.sandbox.push.apple.com" : "api.push.apple.com"
        let url = URI(string: "https://\(host)/3/device/\(deviceToken)")
        var headers = HTTPHeaders()
        headers.replaceOrAdd(name: .authorization, value: "bearer \(jwt)")
        headers.replaceOrAdd(name: "apns-topic", value: credentials.bundleID)
        headers.replaceOrAdd(name: "apns-push-type", value: "alert")
        headers.replaceOrAdd(name: "apns-priority", value: "10")
        headers.contentType = .json
        do {
            let response = try await http.post(url, headers: headers) { request in
                var buffer = ByteBufferAllocator().buffer(capacity: body.count)
                buffer.writeBytes(body)
                request.body = buffer
            }.get()
            if response.status != .ok {
                logger.warning("APNs rejected your-turn push", metadata: ["status": .string("\(response.status.code)")])
            }
        } catch {
            logger.warning("APNs request failed; the match continues")
        }
    }

    private func cachedToken(_ credentials: APNSCredentials) throws -> String {
        let now = Date()
        if let cachedJWT, now.timeIntervalSince(cachedJWT.issuedAt) < 50 * 60 {
            return cachedJWT.token
        }
        let token = try APNSJWT.token(credentials: credentials, issuedAt: now)
        cachedJWT = (token, now)
        return token
    }
}
