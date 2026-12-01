import Foundation
import Security

enum UsageClientError: Error {
    case missingCertificate
    case invalidResponse
    case unauthorized
    case serverError(Int)
}

final class CertificateDelegate:
    NSObject, URLSessionDelegate, @unchecked Sendable {

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (
            URLSession.AuthChallengeDisposition,
            URLCredential?
        ) -> Void
    ) {
        guard
            challenge.protectionSpace.authenticationMethod
                == NSURLAuthenticationMethodServerTrust,
            let trust = challenge.protectionSpace.serverTrust,
            let url = Bundle.main.url(
                forResource: "server-cert",
                withExtension: "cer"
            ),
            let data = try? Data(contentsOf: url),
            let certificate = SecCertificateCreateWithData(
                nil, data as CFData
            )
        else {
            completionHandler(
                .cancelAuthenticationChallenge, nil
            )
            return
        }

        SecTrustSetAnchorCertificates(
            trust, [certificate] as CFArray
        )

        SecTrustSetAnchorCertificatesOnly(trust, true)

        var trustError: CFError?

        let trusted = SecTrustEvaluateWithError(
            trust, &trustError
        )

        print("AIUSAGE: Server host: \(challenge.protectionSpace.host)")
        print("AIUSAGE: Certificate trusted: \(trusted)")
        print("AIUSAGE: Trust error: \(String(describing: trustError))")

        if trusted {
            completionHandler(
                .useCredential,
                URLCredential(trust: trust)
            )
        } else {
            completionHandler(
                .cancelAuthenticationChallenge, nil
            )
        }
    }
}

enum UsageClient {

    static func fetch(
        accessKey: String,
        refresh: Bool = false
    ) async throws -> UsageData {

        let endpoint = refresh ? "refresh" : "usage"

        let url = URL(
            string: "https://REPLACE_WITH_TAILSCALE_IP:8765/\(endpoint)"
        )!

        var request = URLRequest(url: url)

        request.httpMethod = refresh ? "POST" : "GET"
        request.timeoutInterval = refresh ? 30 : 10
        request.cachePolicy = .reloadIgnoringLocalCacheData

        request.setValue(
            "Bearer \(accessKey)",
            forHTTPHeaderField: "Authorization"
        )

        let session = URLSession(
            configuration: .ephemeral,
            delegate: CertificateDelegate(),
            delegateQueue: nil
        )

        defer {
            session.finishTasksAndInvalidate()
        }

        let (data, response) = try await session.data(
            for: request
        )

        guard let response = response as? HTTPURLResponse
        else {
            throw UsageClientError.invalidResponse
        }

        if response.statusCode == 401 {
            throw UsageClientError.unauthorized
        }

        guard response.statusCode == 200 else {
            throw UsageClientError.serverError(
                response.statusCode
            )
        }

        return try UsageData.decode(data)
    }
}
