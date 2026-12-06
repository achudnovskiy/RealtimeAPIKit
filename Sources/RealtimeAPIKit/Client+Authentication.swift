public import Foundation
import HTTPTypes
public import OpenAPIRuntime
public import OpenAPIURLSession

extension Client {
    /// Creates an authenticated client. The default server is the OpenAI API.
    public init(
        bearerToken: String,
        serverURL: URL? = nil,
        transport: any ClientTransport = URLSessionTransport()
    ) throws {
        try self.init(
            serverURL: serverURL ?? Servers.Server1.url(),
            transport: transport,
            middlewares: [BearerAuthentication(token: bearerToken)]
        )
    }
}

private struct BearerAuthentication: ClientMiddleware {
    let token: String

    func intercept(
        _ request: HTTPRequest,
        body: HTTPBody?,
        baseURL: URL,
        operationID: String,
        next: (HTTPRequest, HTTPBody?, URL) async throws -> (HTTPResponse, HTTPBody?)
    ) async throws -> (HTTPResponse, HTTPBody?) {
        var request = request
        request.headerFields[.authorization] = "Bearer \(token)"
        return try await next(request, body, baseURL)
    }
}
