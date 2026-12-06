/// A value that can be sent as JSON null. In an optional session update field,
/// use `nil` to omit the field, `.null` to clear it, and `.value` to set it.
public enum RealtimeNullable<Value: Codable & Hashable & Sendable>: Codable, Hashable, Sendable {
    case null
    case value(Value)

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = container.decodeNil() ? .null : .value(try container.decode(Value.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .value(let value): try container.encode(value)
        }
    }
}

extension KeyedDecodingContainer {
    // Synthesized Decodable uses this overload for optional RealtimeNullable fields.
    func decodeIfPresent<Value>(
        _ type: RealtimeNullable<Value>.Type,
        forKey key: Key
    ) throws -> RealtimeNullable<Value>? {
        contains(key) ? try decode(type, forKey: key) : nil
    }
}
