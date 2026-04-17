import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case server(String)
    case decoding(String)
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The app could not build a valid API request."
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .unauthorized:
            return "Your session has expired. Please sign in again."
        case .server(let message):
            return message
        case .decoding(let message):
            return "The app could not understand the server response: \(message)"
        case .network(let message):
            return message
        }
    }
}

struct EmptyPayload: Decodable {}
struct EmptyRequestBody: Encodable {}

final class APIClient {
    private let session: URLSession
    private let baseURL: URL

    init(session: URLSession = .shared, baseURL: URL = APIClient.defaultBaseURL()) {
        self.session = session
        self.baseURL = baseURL
    }

    func get<Response: Decodable>(
        _ path: String,
        queryItems: [URLQueryItem] = [],
        token: String? = nil
    ) async throws -> Response {
        try await send(method: "GET", path: path, queryItems: queryItems, body: Optional<String>.none, token: token)
    }

    func post<Body: Encodable, Response: Decodable>(
        _ path: String,
        body: Body,
        token: String? = nil
    ) async throws -> Response {
        try await send(method: "POST", path: path, queryItems: [], body: body, token: token)
    }

    func put<Body: Encodable, Response: Decodable>(
        _ path: String,
        body: Body,
        token: String? = nil
    ) async throws -> Response {
        try await send(method: "PUT", path: path, queryItems: [], body: body, token: token)
    }

    func delete<Response: Decodable>(
        _ path: String,
        token: String? = nil
    ) async throws -> Response {
        try await send(method: "DELETE", path: path, queryItems: [], body: Optional<String>.none, token: token)
    }

    func patch<Body: Encodable, Response: Decodable>(
        _ path: String,
        body: Body,
        token: String? = nil
    ) async throws -> Response {
        try await send(method: "PATCH", path: path, queryItems: [], body: body, token: token)
    }

    private func send<Body: Encodable, Response: Decodable>(
        method: String,
        path: String,
        queryItems: [URLQueryItem],
        body: Body?,
        token: String?
    ) async throws -> Response {
        guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = try JSONEncoder.serveHub.encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            switch httpResponse.statusCode {
            case 200 ... 299:
                if data.isEmpty, let empty = EmptyPayload() as? Response {
                    return empty
                }
                do {
                    return try JSONDecoder.serveHub.decode(Response.self, from: data)
                } catch {
                    throw APIError.decoding(error.localizedDescription)
                }
            case 401:
                throw APIError.unauthorized
            default:
                throw APIError.server(serverMessage(from: data, statusCode: httpResponse.statusCode))
            }
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.network(error.localizedDescription)
        }
    }

    private func serverMessage(from data: Data, statusCode: Int) -> String {
        if let payload = try? JSONDecoder().decode([String: String].self, from: data) {
            if let message = payload["message"], !message.isEmpty {
                return message
            }
            if let error = payload["error"], !error.isEmpty {
                return error
            }
        }
        if let text = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty {
            return text
        }
        return "The server returned an error (\(statusCode))."
    }

    private static func defaultBaseURL() -> URL {
        if let configured = Bundle.main.object(forInfoDictionaryKey: "ServeHubAPIBaseURL") as? String,
           let url = URL(string: configured), !configured.isEmpty {
            return url
        }
        return URL(string: "http://127.0.0.1:8080/api/v1")!
    }
}

private extension JSONDecoder {
    static let serveHub: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = ISO8601DateFormatter.withFractionalSeconds.date(from: value)
                ?? ISO8601DateFormatter.internet.date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported date: \(value)")
        }
        return decoder
    }()
}

private extension JSONEncoder {
    static let serveHub: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(ISO8601DateFormatter.withFractionalSeconds.string(from: date))
        }
        return encoder
    }()
}

private extension ISO8601DateFormatter {
    static let withFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()

    static let internet: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()
}
