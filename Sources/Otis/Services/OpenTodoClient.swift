import Foundation

enum OpenTodoAPIError: LocalizedError, Sendable {
    case invalidURL
    case missingCredentials
    case unauthorized
    case forbidden(String)
    case httpError(Int, String)
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL."
        case .missingCredentials:
            return "No API token configured."
        case .unauthorized:
            return "Token rejected (401). Check your API token in Settings → Integrations → API tokens."
        case .forbidden(let detail):
            return "Access denied (403): \(detail)"
        case .httpError(let code, let detail):
            return "Server returned HTTP \(code)\(detail.isEmpty ? "" : ": \(detail)")"
        case .decodingError(let detail):
            return "Could not decode server response: \(detail)"
        }
    }
}

actor OpenTodoClient {
    private var baseURLString: String
    private var apiToken: String
    private let session: URLSession
    private let decoder: JSONDecoder

    init(baseURL: String, token: String) {
        self.baseURLString = KeychainService.normalizeURL(baseURL)
        self.apiToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
    }

    func updateCredentials(baseURL: String, token: String) {
        self.baseURLString = KeychainService.normalizeURL(baseURL)
        self.apiToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func makeRequest(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        idempotencyKey: String? = nil
    ) throws -> URLRequest {
        guard !apiToken.isEmpty else { throw OpenTodoAPIError.missingCredentials }
        guard let url = URL(string: "\(baseURLString)\(path)") else { throw OpenTodoAPIError.invalidURL }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("Bearer \(apiToken)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let idempotencyKey {
            req.setValue(idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
        }
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        }
        return req
    }

    private func perform<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let (data, response) = try await session.data(for: request)
        try validate(response: response, data: data)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw OpenTodoAPIError.decodingError(error.localizedDescription)
        }
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { return }
        switch http.statusCode {
        case 200...299:
            return
        case 401:
            throw OpenTodoAPIError.unauthorized
        case 403:
            throw OpenTodoAPIError.forbidden(extractErrorMessage(from: data))
        default:
            throw OpenTodoAPIError.httpError(http.statusCode, extractErrorMessage(from: data))
        }
    }

    private func extractErrorMessage(from data: Data) -> String {
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let err = obj["error"] as? [String: Any],
           let msg = err["message"] as? String {
            return msg
        }
        return String(data: data.prefix(160), encoding: .utf8) ?? ""
    }

    // MARK: - Verification

    func verifyConnection() async throws {
        let req = try makeRequest(path: "/api/v1/me")
        let (data, response) = try await session.data(for: req)
        try validate(response: response, data: data)
    }

    // MARK: - Fetch Collections

    func fetchTasks() async throws -> [OTTask] {
        let req = try makeRequest(path: "/api/v1/tasks")
        let resp = try await perform(req, as: OTTasksResponse.self)
        return resp.tasks.filter { !$0.isDeleted }
    }

    func fetchProjects() async throws -> [OTProject] {
        let req = try makeRequest(path: "/api/v1/projects")
        let resp = try await perform(req, as: OTProjectsResponse.self)
        return resp.projects.filter { $0.isActive }.sorted { $0.position < $1.position }
    }

    func fetchSections() async throws -> [OTSection] {
        let req = try makeRequest(path: "/api/v1/sections")
        let resp = try await perform(req, as: OTSectionsResponse.self)
        return resp.sections.filter { $0.isActive }.sorted { $0.position < $1.position }
    }

    func fetchLabels() async throws -> [OTLabel] {
        let req = try makeRequest(path: "/api/v1/labels")
        let resp = try await perform(req, as: OTLabelsResponse.self)
        return resp.labels.filter { $0.isActive }.sorted { $0.position < $1.position }
    }

    // MARK: - Task Mutations

    func createTask(
        title: String,
        description: String = "",
        projectId: String? = nil,
        sectionId: String? = nil,
        parentId: String? = nil,
        dueDate: String? = nil,
        priority: Int = 4,
        labels: [String] = []
    ) async throws -> OTTask {
        var payload: [String: Any] = [
            "title": title,
            "priority": priority
        ]
        if !description.isEmpty { payload["description"] = description }
        if let projectId, !projectId.isEmpty { payload["project_id"] = projectId }
        if let sectionId, !sectionId.isEmpty { payload["section_id"] = sectionId }
        if let parentId, !parentId.isEmpty { payload["parent_id"] = parentId }
        if let dueDate, !dueDate.isEmpty {
            payload["due"] = ["date": dueDate]
        }
        if !labels.isEmpty { payload["labels"] = labels }

        let req = try makeRequest(
            path: "/api/v1/tasks",
            method: "POST",
            body: payload,
            idempotencyKey: UUID().uuidString
        )
        return try await perform(req, as: OTTask.self)
    }

    func patchTask(id: String, jsonBody: Data) async throws -> OTTask {
        var req = try makeRequest(path: "/api/v1/tasks/\(id)", method: "PATCH")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = jsonBody
        return try await perform(req, as: OTTask.self)
    }

    func deleteTask(id: String) async throws {
        let req = try makeRequest(path: "/api/v1/tasks/\(id)", method: "DELETE")
        let (data, response) = try await session.data(for: req)
        try validate(response: response, data: data)
    }

    func createProject(name: String, color: String = "") async throws -> OTProject {
        var payload: [String: Any] = ["name": name]
        if !color.isEmpty { payload["color"] = color }
        let req = try makeRequest(
            path: "/api/v1/projects",
            method: "POST",
            body: payload,
            idempotencyKey: UUID().uuidString
        )
        return try await perform(req, as: OTProject.self)
    }

    // MARK: - SSE Live Sync Stream

    nonisolated func eventStream(baseURL: String, token: String) -> AsyncStream<String> {
        AsyncStream { continuation in
            let task = Task {
                let normalized = KeychainService.normalizeURL(baseURL)
                guard !token.isEmpty, let url = URL(string: "\(normalized)/api/v1/sync/events") else {
                    continuation.finish()
                    return
                }

                let config = URLSessionConfiguration.default
                config.timeoutIntervalForRequest = 300
                config.timeoutIntervalForResource = 86400
                let streamSession = URLSession(configuration: config)

                while !Task.isCancelled {
                    var req = URLRequest(url: url)
                    req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                    req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")

                    do {
                        let (bytes, response) = try await streamSession.bytes(for: req)
                        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                            try await Task.sleep(for: .seconds(15))
                            continue
                        }
                        for try await line in bytes.lines {
                            if Task.isCancelled { break }
                            if line.hasPrefix("data:") || line.hasPrefix("event:") {
                                continuation.yield(line)
                            }
                        }
                    } catch {
                        if Task.isCancelled { break }
                    }
                    try? await Task.sleep(for: .seconds(5))
                }
                continuation.finish()
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}
