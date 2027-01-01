import Foundation
import Subprocess

/// A shell action.
public struct Run {

  private let script: Script
  private let outputLimit: Int

  /// Creates a shell action.
  ///
  /// > Note: Exceeding the string limit throws a Subprocess error instead of
  ///         returning partial output.
  ///
  /// - Parameters:
  ///   - script: The script to run.
  ///   - outputLimit: The string limit for standard output
  ///                  and standard error.
  public init(_ script: Script, outputLimit: Int = .max) {
    precondition(outputLimit >= 0, "The output limit must not be negative.")
    self.script = script
    self.outputLimit = outputLimit
  }
}

extension Run: Action {

  public func perform(context: inout Context) async throws {

    let result = try await run(
      .path("/bin/sh"),
      arguments: ["-c", script.value],
      environment: .inherit.updating(script.environment(context: context)),
      output: .string(limit: outputLimit),
      error: .string(limit: outputLimit)
    )

    switch result.terminationStatus.isSuccess {
    case true:
      context.append(Success(
        standardOutput: result.standardOutput,
        standardError: result.standardError
      ))

    case false:
      throw Failure(
        status: result.terminationStatus,
        standardOutput: result.standardOutput,
        standardError: result.standardError
      )
    }
  }
}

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
          .precision(.integerLength(1...))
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
        .precision(.integerLength(1...))
        .grouping(.never)
        .locale(Locale(identifier: "en_US_POSIX"))
    )

    value.append("$__RELAY_RUN_VARIABLE_\(key)")

    variables.append(Run.Script.Variable { context in
      try context.value(for: type).description
    })
  }
}

// MARK: - Run.Success

extension Run {

  public struct Success: Context.Item {

    public let standardOutput: StandardOutput
    public let standardError: StandardError

    fileprivate init(standardOutput: String, standardError: String) {
      self.standardOutput = StandardOutput(value: standardOutput)
      self.standardError = StandardError(value: standardError)
    }
  }
}

// MARK: - Run.Failure

extension Run {

  public struct Failure: Error {

    public let status: TerminationStatus
    public let standardOutput: StandardOutput
    public let standardError: StandardError

    fileprivate init(
      status: TerminationStatus,
      standardOutput: String,
      standardError: String
    ) {
      self.status = status
      self.standardOutput = StandardOutput(value: standardOutput)
      self.standardError = StandardError(value: standardError)
    }
  }
}

// MARK: - Run.StandardOutput

extension Run {

  public struct StandardOutput: Sendable {
    fileprivate let value: String
  }
}

extension String {

  public init(_ output: Run.StandardOutput) {
    self = output.value
  }
}

// MARK: - Run.StandardError

extension Run {

  public struct StandardError: Sendable {
    fileprivate let value: String
  }
}

extension String {

  public init(_ error: Run.StandardError) {
    self = error.value
  }
}
