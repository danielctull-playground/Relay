import Foundation
import Testing
import Relay

@Suite("Context")
struct ContextTests {

  private struct A: Context.Item, Equatable {
    let value = UUID().uuidString
  }

  private struct B: Context.Item, Equatable {
    let value = UUID().uuidString
  }

  private struct C: Context.Item, Equatable {}

  @Suite struct Builder {

    @Test func `one item`() {

      let a = A()
      let context = Context {
        a
      }

      #expect(context[A.self] == a)
      #expect(context[B.self] == nil)
    }

    @Test func `multiple items`() {

      let a = A()
      let b = B()
      let context = Context {
        a
        b
      }

      #expect(context[A.self] == a)
      #expect(context[B.self] == b)
      #expect(context[C.self] == nil)
    }

    @Test func `nested contexts`() {

      let a = A()
      let b = B()
      let c1 = Context { a }
      let c2 = Context { b }
      let context = Context {
        c1
        c2
      }

      #expect(context[A.self] == a)
      #expect(context[B.self] == b)
      #expect(context[C.self] == nil)
    }

    @Test func `later items override prior items`() {

      let a1 = A()
      let a2 = A()
      let context = Context {
        a1
        a2
      }

      #expect(context[A.self] == a2)
      #expect(context[B.self] == nil)
      #expect(context[C.self] == nil)
    }
  }
}
