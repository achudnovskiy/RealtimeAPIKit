extension APIProtocol {
    /// Creates a client secret for a Realtime session.
    public func createClientSecret(
        for session: Components.Schemas.RealtimeSessionCreateRequestGA,
        expiresAfter: Components.Schemas.RealtimeCreateClientSecretRequest.expires_afterPayload? = nil
    ) async throws -> Components.Schemas.RealtimeCreateClientSecretResponse {
        let output = try await create_hyphen_realtime_hyphen_client_hyphen_secret(
            body: .json(.init(expires_after: expiresAfter, session: .RealtimeSessionCreateRequestGA(session)))
        )
        return try output.ok.body.json
    }

    /// Creates a client secret for a transcription session.
    public func createClientSecret(
        for session: Components.Schemas.RealtimeTranscriptionSessionCreateRequestGA,
        expiresAfter: Components.Schemas.RealtimeCreateClientSecretRequest.expires_afterPayload? = nil
    ) async throws -> Components.Schemas.RealtimeCreateClientSecretResponse {
        let output = try await create_hyphen_realtime_hyphen_client_hyphen_secret(
            body: .json(
                .init(
                    expires_after: expiresAfter,
                    session: .RealtimeTranscriptionSessionCreateRequestGA(session)
                ))
        )
        return try output.ok.body.json
    }

    /// Creates a client secret for a translation session.
    public func createClientSecret(
        for session: Components.Schemas.RealtimeTranslationSessionCreateRequest,
        expiresAfter: Components.Schemas.RealtimeTranslationClientSecretCreateRequest.expires_afterPayload? = nil
    ) async throws -> Components.Schemas.RealtimeTranslationClientSecretCreateResponse {
        let output = try await create_hyphen_realtime_hyphen_translation_hyphen_client_hyphen_secret(
            body: .json(.init(expires_after: expiresAfter, session: session))
        )
        return try output.ok.body.json
    }
}
