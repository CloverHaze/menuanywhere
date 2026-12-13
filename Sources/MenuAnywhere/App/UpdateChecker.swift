import Foundation

protocol UpdateChecker {
    func check(completion: @escaping (Result<String?, Error>) -> Void)
}

struct JSONUpdateChecker: UpdateChecker {
    private struct Feed: Decodable { let version: String }
    private enum FeedError: LocalizedError {
        case invalidResponse
        var errorDescription: String? { "The update feed returned an invalid response." }
    }

    let url: URL?

    func check(completion: @escaping (Result<String?, Error>) -> Void) {
        guard let url else { completion(.success(nil)); return }
        let request = URLRequest(url: url, timeoutInterval: 10)
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error { completion(.failure(error)); return }
            guard let data, let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode) else {
                completion(.failure(FeedError.invalidResponse))
                return
            }
            do { completion(.success(try JSONDecoder().decode(Feed.self, from: data).version)) }
            catch { completion(.failure(error)) }
        }.resume()
    }
}

final class UpdateStatus {
    private let settings: Settings
    private let checker: UpdateChecker
    private let configured: Bool
    private(set) var checking = false
    private(set) var message = ""
    var didChange: (() -> Void)?

    init(settings: Settings) {
        self.settings = settings
        let url = (Bundle.main.object(forInfoDictionaryKey: "UpdateFeedURL") as? String).flatMap(URL.init(string:))
        configured = url != nil
        checker = JSONUpdateChecker(url: url)
        if !configured { message = "No update feed configured." }
    }

    func checkIfDue() {
        guard configured, settings.values.autoCheckUpdates,
              settings.values.lastUpdateCheck.map({ Date().timeIntervalSince($0) >= 86_400 }) ?? true else { return }
        check()
    }

    func check() {
        guard !checking else { return }
        checking = true
        message = "Checking…"
        didChange?()
        checker.check { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                self.checking = false
                self.settings.set(\.lastUpdateCheck, Date())
                switch result {
                case .failure(let error): self.message = error.localizedDescription
                case .success(let version):
                    if let version {
                        self.message = version.compare(AppInfo.version, options: .numeric) == .orderedDescending
                            ? "Version \(version) is available." : "You’re up to date."
                    } else {
                        self.message = "No update feed configured."
                    }
                }
                self.didChange?()
            }
        }
    }
}
