import Foundation
import Testing
import Relay

@Suite("Action")
struct ActionTests {

  private struct Append<Item: Context.Item>: Action {
    let item: Item
    func perform(context: inout Context) async throws {
      context.append(item)
    }
  }

  private struct A: Context.Item, Equatable {
    let value = UUID().uuidString
  }

  private struct B: Context.Item, Equatable {
    let value = UUID().uuidString
  }

  private struct C: Context.Item, Equatable {}

  @Suite struct Builder {

    @Test func `one action`() async throws {

      let a = A()

      @Action.Builder var action: some Action {
        Append(item: a)
      }

      var context = Context.empty
      try await action.perform(context: &context)

      #expect(try context.value(for: A.self) == a)
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: B.self)
      }
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: C.self)
      }
    }

    @Test func `multiple actions`() async throws {

      let a = A()
      let b = B()

      @Action.Builder var action: some Action {
        Append(item: a)
        Append(item: b)
      }

      var context = Context.empty
      try await action.perform(context: &context)

      #expect(try context.value(for: A.self) == a)
      #expect(try context.value(for: B.self) == b)
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: C.self)
      }
    }

    @Test func `nested actions`() async throws {

      let a = A()
      let b = B()

      @Action.Builder var action1: some Action {
        Append(item: a)
      }

      @Action.Builder var action2: some Action {
        Append(item: b)
      }

      @Action.Builder var action: some Action {
        action1
        action2
      }

      var context = Context.empty
      try await action.perform(context: &context)

      #expect(try context.value(for: A.self) == a)
      #expect(try context.value(for: B.self) == b)
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: C.self)
      }
    }

    @Test func `later actions run later`() async throws {

      let a1 = A()
      let a2 = A()

      @Action.Builder var action: some Action {
        Append(item: a1)
        Append(item: a2)
      }

      var context = Context.empty
      try await action.perform(context: &context)

      #expect(try context.value(for: A.self) == a2)
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: B.self)
      }
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: C.self)
      }
    }
  }
}
