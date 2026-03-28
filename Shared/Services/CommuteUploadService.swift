import Foundation

final class CommuteUploadService {
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        self.encoder = encoder

        self.decoder = JSONDecoder()
    }

    func upload(_ payload: CommuteUpload) async throws -> String {
        guard let url = URL(string: "http://127.0.0.1:8080") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }

        return String(data: data, encoding: .utf8) ?? "No response body"
    }

    func fetchLatest() async throws -> CommuteUpload {
        guard let url = URL(string: "http://127.0.0.1:8080") else {
            throw URLError(.badURL)
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }

        return try decoder.decode(CommuteUpload.self, from: data)
    }
}
