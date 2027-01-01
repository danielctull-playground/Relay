import Foundation
import Testing
@testable import Relay

@Suite("Run")
struct RunTests {

  @Test func `appends Success to context on success`() async throws {

    struct Message: Context.Item, CustomStringConvertible {
      let description = "a 'quoted' value\n$(not a command) *"
    }

    let message = Message()
    var context = Context { message }

    let run = Run("""
      printf '%s' "\(Message.self)"; printf '%s' 'warning' >&2
      """)

    try await run.perform(context: &context)

    let success = try context.value(for: Run.Success.self)
    #expect(String(success.standardOutput) == message.description)
    #expect(String(success.standardError) == "warning")
  }

  @Test func `throws Failure on run failure`() async throws {

    var context = Context.empty
    let run = Run("printf 'output'; printf 'error' >&2; exit 7")

    let failure = try await #require(throws: Run.Failure.self) {
      try await run.perform(context: &context)
    }

    #expect(failure.status == .exited(7))
    #expect(String(failure.standardOutput) == "output")
    #expect(String(failure.standardError) == "error")
  }

  @Test func `throws Context.NotFound on missing input`() async throws {

    struct Message: Context.Item, CustomStringConvertible {
      let description: String
    }

    var context = Context.empty
    let run = Run("""
      printf '%s' "\(Message.self)"
      """)

    await #expect(throws: Context.NotFound<Message>.self) {
      try await run.perform(context: &context)
    }

    #expect(throws: Context.NotFound<Run.Success>.self) {
      try context.value(for: Run.Success.self)
    }
  }

  @Test func `throws Failure on signal termination`() async throws {

    var context = Context.empty
    let run = Run("kill -TERM $$")

    let failure = try await #require(throws: Run.Failure.self) {
      try await run.perform(context: &context)
    }

    #expect(failure.status == .signaled(15))
  }

  @Test func `exits if output limit is negative`() async throws {

    await #expect(processExitsWith: .failure) {
      _ = Run("", outputLimit: -1)
    }
  }

  @Test func `throws Subprocess error if output limit is exceeded`() async throws {

    var context = Context.empty
    let run = Run("printf '12345'", outputLimit: 4)

    await #expect(throws: Error.self) {
      try await run.perform(context: &context)
    }

    #expect(throws: Context.NotFound<Run.Success>.self) {
      try context.value(for: Run.Success.self)
    }
  }

  @Suite struct Script {

    @Test func `initialise with literal`() throws {
      let script: Run.Script = "git stash"
      #expect(script.value == "git stash")
      #expect(try script.environment(context: .empty) == [:])
    }

    struct Message: Context.Item, Equatable, CustomStringConvertible {
      let description = UUID().uuidString
    }

    @Test func `one variable`() throws {

      let message = Message()
      let context = Context { message }

      let script: Run.Script = """
        git commit -m "\(Message.self)"
        """

      #expect(script.value == #"git commit -m "$__RELAY_RUN_VARIABLE_0""#)
      #expect(try script.environment(context: context) == [
        "__RELAY_RUN_VARIABLE_0" : message.description
      ])
    }

    @Test func `environment expansion throws if item is not found`() throws {

      let script: Run.Script = "\(Message.self)"

      #expect(script.value == "$__RELAY_RUN_VARIABLE_0")
      #expect(throws: Context.NotFound<Message>.self) {
        try script.environment(context: .empty)
      }
    }

    @Test func `two variables`() throws {

      struct Base: Context.Item, CustomStringConvertible {
        let description = UUID().uuidString
      }

      struct Target: Context.Item, CustomStringConvertible {
        let description = UUID().uuidString
      }

      let base = Base()
      let target = Target()
      let context = Context {
        base
        target
      }

      let script: Run.Script = """
        git diff "\(Base.self)" "\(Target.self)" --
        """

      #expect(script.value == """
        git diff "$__RELAY_RUN_VARIABLE_0" "$__RELAY_RUN_VARIABLE_1" --
        """)

      #expect(try script.environment(context: context) == [
        "__RELAY_RUN_VARIABLE_0": base.description,
        "__RELAY_RUN_VARIABLE_1": target.description,
      ])
    }

    @Test func `three variables`() throws {

      struct Name: Context.Item, CustomStringConvertible {
        let description = UUID().uuidString
      }

      struct Email: Context.Item, CustomStringConvertible {
        let description = UUID().uuidString
      }

      let name = Name()
      let email = Email()
      let message = Message()
      let context = Context {
        name
        email
        message
      }

      let script: Run.Script = """
        git -c user.name="\(Name.self)" \
        -c user.email="\(Email.self)" \
        commit -m "\(Message.self)"
        """

      #expect(script.value == """
        git -c user.name="$__RELAY_RUN_VARIABLE_0" \
        -c user.email="$__RELAY_RUN_VARIABLE_1" \
        commit -m "$__RELAY_RUN_VARIABLE_2"
        """)

      #expect(try script.environment(context: context) == [
        "__RELAY_RUN_VARIABLE_0": name.description,
        "__RELAY_RUN_VARIABLE_1": email.description,
        "__RELAY_RUN_VARIABLE_2": message.description,
      ])
    }

    @Test func `number of variables is unlimited`() throws {

      var interpolation = Run.Script.Interpolation(literalCapacity: 0, interpolationCount: 101)
      for _ in 0..<101 {
        interpolation.appendInterpolation(Message.self)
      }
      let script = Run.Script(stringInterpolation: interpolation)

      let message = Message()

      #expect(script.value.hasSuffix("$__RELAY_RUN_VARIABLE_100"))

      let environment = try script.environment(context: Context { message })
      #expect(environment.count == 101)
      #expect(environment["__RELAY_RUN_VARIABLE_100"] == message.description)
    }
  }
}
