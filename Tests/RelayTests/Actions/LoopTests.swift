import Foundation
import Testing
import Relay

@Suite("Loop")
struct LoopTests {

  private struct A: Context.Item, Equatable {
    let value: Int
  }

  private struct Increment: Action {
    func perform(context: inout Context) async throws {
      let a = try context.value(for: A.self)
      context.append(A(value: a.value + 1))
    }
  }

  @Test func `catch allows the error to be handled`() async throws {

    let loop = Loop {
      Increment()
    } while: { context in
      try context.value(for: A.self).value < 5
    }

    var context = Context { A(value: 0) }
    try await loop.perform(context: &context)

    #expect(try context.value(for: A.self) == A(value: 5))
  }

  @Test func `catch allows the errondled`() async throws {

    struct B: Context.Item, Equatable {
      let value: Int
    }

    struct Append: Action {
      func perform(context: inout Context) async throws {
        let a = try context.value(for: A.self)
        if a.value > 5 {
          context.append(B(value: a.value))
        }
      }
    }

    let loop = Loop(until: B.self) {
      Increment()
      Append()
    }

    var context = Context { A(value: 0) }
    try await loop.perform(context: &context)
    print(try context.value(for: A.self) )
    #expect(try context.value(for: A.self) == A(value: 6))
    #expect(try context.value(for: B.self) == B(value: 6))
  }
}
