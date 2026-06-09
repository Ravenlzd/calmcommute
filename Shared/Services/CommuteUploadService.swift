import Foundation
import Darwin

final class CommuteUploadService {
    private let storageKey = "calmcommute.latestUpload"
    private let backendURLKey = "calmcommute.backendURL"
    private let encoder: JSONEncoder

    init() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
    }

    var backendURLString: String {
        get {
            UserDefaults.standard.string(forKey: backendURLKey) ?? ""
        }
        set {
            UserDefaults.standard.set(Self.normalizedBaseURL(newValue), forKey: backendURLKey)
        }
    }

    func upload(_ payload: CommuteUpload) async throws -> String {
        let data = try encoder.encode(payload)
        UserDefaults.standard.set(data, forKey: storageKey)

        var failures: [String] = []
        let baseURLs = await backendCandidates()

        for baseURL in baseURLs {
            guard let url = URL(string: "\(baseURL)/api/commutes") else { continue }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 4
            request.httpBody = data

            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode) else {
                    throw URLError(.badServerResponse)
                }

                backendURLString = baseURL
                return "Synced to laptop dashboard at \(baseURL)"
            } catch {
                failures.append("\(baseURL): \(error.localizedDescription)")
            }
        }

        throw BackendConnectionError(failures: failures)
    }

    func deleteLatest() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    func deleteRemoteUploads() async throws -> String {
        var failures: [String] = []
        let baseURLs = await backendCandidates()

        for baseURL in baseURLs {
            guard let url = URL(string: "\(baseURL)/api/uploads") else { continue }

            var request = URLRequest(url: url)
            request.httpMethod = "DELETE"
            request.timeoutInterval = 4

            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode) else {
                    throw URLError(.badServerResponse)
                }

                backendURLString = baseURL
                return "Laptop dashboard cleared at \(baseURL)"
            } catch {
                failures.append("\(baseURL): \(error.localizedDescription)")
            }
        }

        throw BackendConnectionError(failures: failures)
    }

    private func backendCandidates() async -> [String] {
        var candidates: [String] = []

        for discoveredURL in await BackendDiscoveryService().discover() {
            candidates.append(Self.normalizedBaseURL(discoveredURL.absoluteString))
        }

        if !backendURLString.isEmpty {
            candidates.append(Self.normalizedBaseURL(backendURLString))
        }

        #if targetEnvironment(simulator)
        candidates.append("http://localhost:8080")
        candidates.append("http://127.0.0.1:8080")
        #endif

        return Array(NSOrderedSet(array: candidates).compactMap { $0 as? String })
    }

    private static func normalizedBaseURL(_ value: String) -> String {
        var trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return ""
        }

        if !trimmed.localizedCaseInsensitiveContains("://") {
            trimmed = "http://\(trimmed)"
        }

        if let url = URL(string: trimmed),
           let scheme = url.scheme,
           let host = url.host {
            let port = url.port.map { ":\($0)" } ?? ""
            return "\(scheme)://\(host)\(port)"
        }

        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        return trimmed
    }
}

private struct BackendConnectionError: LocalizedError {
    let failures: [String]

    var errorDescription: String? {
        guard !failures.isEmpty else {
            return "Could not find the CalmCommute backend."
        }

        return "Could not connect. Tried \(failures.joined(separator: " | "))"
    }
}

private final class BackendDiscoveryService: NSObject, NetServiceBrowserDelegate, NetServiceDelegate, @unchecked Sendable {
    private let browser = NetServiceBrowser()
    private var continuation: CheckedContinuation<[URL], Never>?
    private var services: [NetService] = []
    private var didFinish = false

    func discover(timeout: TimeInterval = 2.5) async -> [URL] {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            browser.delegate = self
            browser.searchForServices(ofType: "_calmcommute._tcp.", inDomain: "local.")

            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self] in
                self?.finish(with: [])
            }
        }
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        services.append(service)
        service.delegate = self
        service.resolve(withTimeout: 1.5)
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        var urls: [URL] = []

        if let hostName = sender.hostName,
           let url = URL(string: "http://\(hostName):\(sender.port)") {
            urls.append(url)
        }

        urls.append(contentsOf: sender.addresses?.compactMap { address in
            Self.ipv4URL(from: address, port: sender.port)
        } ?? [])

        finish(with: urls.compactMap { $0 })
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {
        if !didFinish {
            finish(with: [])
        }
    }

    private func finish(with urls: [URL]) {
        guard !didFinish else { return }
        didFinish = true
        browser.stop()
        continuation?.resume(returning: urls)
        continuation = nil
        services.removeAll()
    }

    private static func ipv4URL(from data: Data, port: Int) -> URL? {
        data.withUnsafeBytes { pointer -> URL? in
            guard let sockaddrPointer = pointer.baseAddress?.assumingMemoryBound(to: sockaddr.self),
                  sockaddrPointer.pointee.sa_family == sa_family_t(AF_INET) else {
                return nil
            }

            let sockaddrInPointer = pointer.baseAddress!.assumingMemoryBound(to: sockaddr_in.self)
            var address = sockaddrInPointer.pointee.sin_addr
            var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
            guard inet_ntop(AF_INET, &address, &buffer, socklen_t(INET_ADDRSTRLEN)) != nil else {
                return nil
            }

            return URL(string: "http://\(String(cString: buffer)):\(port)")
        }
    }
}
