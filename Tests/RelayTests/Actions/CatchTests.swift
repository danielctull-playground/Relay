import Foundation
import Testing
import Relay

@Suite("Catch")
struct CatchTests {

  private struct Throw<E: Error>: Action {
    let error: E
    func perform(context: inout Context) async throws {
      throw error
    }
  }

  private struct E: Error, Equatable {
    let value = UUID().uuidString
  }

  private struct A<Value: Equatable>: Context.Item, Equatable {
    let value: Value
  }

  @Test func `catch allows the error to be handled`() async throws {

    let error = E()

    @Action.Builder var action: some Action {
      Throw(error: error)
        .catch(E.self) { error, context in
          context.append(A(value: error))
        }
    }

    var context = Context.empty
    try await action.perform(context: &context)
    #expect(try context.value(for: A<E>.self) == A(value: error))
  }

  @Test func `catching blocks the failure flowing up`() async throws {

    let error = E()

    @Action.Builder var action: some Action {
      Throw(error: error)
        .catch(E.self)
    }

    var context = Context.empty
    try await action.perform(context: &context)
  }

  // A test to check the test code.
  @Test func `Throw throws an error`() async throws {
    let action = Throw(error: E())
    var context = Context.empty
    await #expect(throws: E.self) {
      try await action.perform(context: &context)
    }
  }
}
