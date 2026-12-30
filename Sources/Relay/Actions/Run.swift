import Foundation
import Subprocess

public enum Run {}

// MARK: - Run.Script

extension Run {

  public struct Script {
    let value: String
    private let variables: [Variable]
  }
}

extension Run.Script {

  func environment(context: Context) throws -> [Environment.Key: String] {
    Dictionary(uniqueKeysWithValues: try variables.enumerated().map { index, variable in

      let value = try variable.expand(context)

      let index = index.formatted(
        .number
          .precision(.integerLength(2))
          .grouping(.never)
          .locale(Locale(identifier: "en_US_POSIX"))
      )

      let key = Environment.Key(stringLiteral: "__RELAY_RUN_VARIABLE_\(index)")

      return (key, value)
    })
  }
}

extension Run.Script: ExpressibleByStringLiteral {
  public init(stringLiteral value: StaticString) {
    self.init(
      value: value.withUTF8Buffer { String(decoding: $0, as: UTF8.self) },
      variables: []
    )
  }
}

extension Run.Script: ExpressibleByStringInterpolation {
  public init(stringInterpolation interpolation: Interpolation) {
    self.init(value: interpolation.value, variables: interpolation.variables)
  }
}

// MARK: - Run.Script.Variable

extension Run.Script {

  struct Variable {
    let expand: (Context) throws -> String
  }
}

// MARK: - Run.Script.Interpolation

extension Run.Script {

  public struct Interpolation {
    fileprivate var value: String
    fileprivate var variables: [Variable]
  }
}

extension Run.Script.Interpolation: StringInterpolationProtocol {

  public init(literalCapacity: Int, interpolationCount: Int) {
    self.init(value: "", variables: [])
    // 24 is the length of a environment variable: $__RELAY_RUN_VARIABLE_NN
    value.reserveCapacity(literalCapacity + interpolationCount * 24)
    variables.reserveCapacity(interpolationCount)
  }

  public mutating func appendLiteral(_ literal: StaticString) {
    value.append(literal.withUTF8Buffer { String(decoding: $0, as: UTF8.self) })
  }

  public mutating func appendInterpolation<Item>(
    _ type: Item.Type
  ) where Item: Context.Item, Item: CustomStringConvertible {

    let key = variables.count.formatted(
      .number
        .precision(.integerLength(2))
        .grouping(.never)
        .locale(Locale(identifier: "en_US_POSIX"))
    )

    value.append("$__RELAY_RUN_VARIABLE_\(key)")

    variables.append(Run.Script.Variable { context in
      try context.value(for: type).description
    })
  }
}
