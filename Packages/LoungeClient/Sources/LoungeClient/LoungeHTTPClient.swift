import Foundation
import LoungeCore

public struct LoungeHTTPError: Error, Equatable {
    public var status: Int
    public var message: String

    public init(status: Int, message: String) {
        self.status = status
        self.message = message
    }
}

public enum LoungeServerURL {
    public static func httpBase(from string: String) -> URL? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: trimmed),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              components.host != nil else {
            return nil
        }
        return components.url
    }

    public static func webSocketURL(sessionId: SessionID, httpBase: URL) -> URL? {
        guard var components = URLComponents(url: httpBase, resolvingAgainstBaseURL: false) else { return nil }
        switch components.scheme?.lowercased() {
        case "https": components.scheme = "wss"
        case "http": components.scheme = "ws"
        default: return nil
        }
        components.path = "/v1/sessions/\(sessionId.rawValue)/ws"
        components.query = nil
        components.fragment = nil
        return components.url
    }
}

/// `POST /v1/register`, `POST /v1/sessions`, `POST /v1/sessions/:id/join`.
public struct LoungeHTTPClient: Sendable {
    public var baseURL: URL
    public var session: URLSession

    public init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    public func register(_ body: RegisterRequest) async throws -> RegisterResponse {
        try await send(path: "v1/register", token: nil, body: body)
    }

    public func createSession(accessToken: String, displayName: String) async throws -> CreateSessionResponse {
        try await send(
            path: "v1/sessions",
            token: accessToken,
            body: CreateSessionRequest(displayName: displayName)
        )
    }

    public func join(accessToken: String, body: JoinSessionRequest) async throws {
        let path = "v1/sessions/\(body.sessionId.rawValue)/join"
        let _: EmptyResponse = try await send(path: path, token: accessToken, body: body, allowEmpty: true)
    }

    public func registerDevice(accessToken: String, deviceToken: String) async throws {
        let _: EmptyResponse = try await send(
            path: "v1/devices",
            token: accessToken,
            body: RegisterDeviceRequest(token: deviceToken),
            allowEmpty: true
        )
    }

    private func endpoint(_ path: String) -> URL? {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else { return nil }
        components.path = "/" + path
        components.query = nil
        components.fragment = nil
        return components.url
    }

    private struct EmptyResponse: Decodable {}

    private struct ServerFailure: Decodable {
        var reason: String?
    }

    private func send<Body: Encodable, Response: Decodable>(
        path: String,
        token: String?,
        body: Body,
        allowEmpty: Bool = false
    ) async throws -> Response {
        guard let url = endpoint(path) else {
            throw LoungeHTTPError(status: 0, message: "The server address isn’t valid.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try LiveCoding.encoder().encode(body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw LoungeHTTPError(status: 0, message: "Can’t reach the server.")
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if (200..<300).contains(status) {
            if allowEmpty || data.isEmpty {
                if let empty = EmptyResponse() as? Response { return empty }
            }
            do {
                return try LiveCoding.decoder().decode(Response.self, from: data)
            } catch {
                throw LoungeHTTPError(status: status, message: "The server sent an unexpected response.")
            }
        }
        let reason = (try? LiveCoding.decoder().decode(ServerFailure.self, from: data))?.reason
        let message = reason?.isEmpty == false ? reason! : "The server rejected that (\(status))."
        throw LoungeHTTPError(status: status, message: message)
    }
}
