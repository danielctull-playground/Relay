import Foundation
import Testing
@testable import Relay

@Suite("Run")
struct RunTests {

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

      #expect(script.value == #"git commit -m "$__RELAY_RUN_VARIABLE_00""#)
      #expect(try script.environment(context: context) == [
        "__RELAY_RUN_VARIABLE_00" : message.description
      ])
    }

    @Test func `environment expansion throws if item is not found`() throws {

      let script: Run.Script = "\(Message.self)"

      #expect(script.value == "$__RELAY_RUN_VARIABLE_00")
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
        git diff "$__RELAY_RUN_VARIABLE_00" "$__RELAY_RUN_VARIABLE_01" --
        """)

      #expect(try script.environment(context: context) == [
        "__RELAY_RUN_VARIABLE_00": base.description,
        "__RELAY_RUN_VARIABLE_01": target.description,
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
        git -c user.name="$__RELAY_RUN_VARIABLE_00" \
        -c user.email="$__RELAY_RUN_VARIABLE_01" \
        commit -m "$__RELAY_RUN_VARIABLE_02"
        """)

      #expect(try script.environment(context: context) == [
        "__RELAY_RUN_VARIABLE_00": name.description,
        "__RELAY_RUN_VARIABLE_01": email.description,
        "__RELAY_RUN_VARIABLE_02": message.description,
      ])
    }
  }
}
