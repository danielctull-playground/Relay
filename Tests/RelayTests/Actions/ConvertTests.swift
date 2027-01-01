import Foundation
import Testing
import Relay

@Suite("Convert")
struct ConvertTests {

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
    let value: String
  }

  @Test func `appends a converted item when found in the context`() async throws {

    let a = A()

    let action = Append(item: a)
      .convert(A.self) { B(value: $0.value) }

    var context = Context.empty
    try await action.perform(context: &context)
    #expect(try context.value(for: A.self) == a)
    #expect(try context.value(for: B.self).value == a.value)
  }
}
