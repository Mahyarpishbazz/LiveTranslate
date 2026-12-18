import Foundation

/// ترجمه انگلیسی -> فارسی از طریق سرویس آنلاین گوگل (بدون API key).
/// توجه: Translation framework اپل فارسی را پشتیبانی نمی‌کند، برای همین آنلاین است.
actor Translator {
    private var cache: [String: String] = [:]

    func translate(_ text: String) async -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let hit = cache[trimmed] { return hit }

        var comps = URLComponents(string: "https://translate.googleapis.com/translate_a/single")!
        comps.queryItems = [
            URLQueryItem(name: "client", value: "gtx"),
            URLQueryItem(name: "sl", value: "en"),
            URLQueryItem(name: "tl", value: "fa"),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "q", value: trimmed)
        ]
        guard let url = comps.url else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let root = try JSONSerialization.jsonObject(with: data) as? [Any],
                  let segments = root.first as? [Any] else { return nil }
            let result = segments
                .compactMap { ($0 as? [Any])?.first as? String }
                .joined()
            guard !result.isEmpty else { return nil }
            cache[trimmed] = result
            return result
        } catch {
            return nil
        }
    }
}
