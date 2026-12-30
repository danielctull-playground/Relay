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

  @Test func `empty context has no items`() throws {

    #expect(throws: Context.ItemNotFound.self) {
      try Context.empty.value(for: A.self)
    }

    #expect(throws: Context.ItemNotFound.self) {
      try Context.empty.value(for: B.self)
    }

    #expect(throws: Context.ItemNotFound.self) {
      try Context.empty.value(for: C.self)
    }
  }

  @Test func `append adds the item to the end of the context`() throws {

    let a = A()

    var context = Context.empty
    context.append(a)

    #expect(try context.value(for: A.self) == a)
    #expect(throws: Context.ItemNotFound.self) {
      try context.value(for: B.self)
    }
    #expect(throws: Context.ItemNotFound.self) {
      try context.value(for: C.self)
    }
  }

  @Test func `append overrides prior items`() throws {

    let a1 = A()
    let a2 = A()

    var context = Context {
      a1
    }

    context.append(a2)

    #expect(try context.value(for: A.self) == a2)
    #expect(throws: Context.ItemNotFound.self) {
      try context.value(for: B.self)
    }
    #expect(throws: Context.ItemNotFound.self) {
      try context.value(for: C.self)
    }
  }

  @Suite struct Builder {

    @Test func `one item`() throws {

      let a = A()
      let context = Context {
        a
      }

      #expect(try context.value(for: A.self) == a)
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: B.self)
      }
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: C.self)
      }
    }

    @Test func `multiple items`() throws {

      let a = A()
      let b = B()
      let context = Context {
        a
        b
      }

      #expect(try context.value(for: A.self) == a)
      #expect(try context.value(for: B.self) == b)
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: C.self)
      }
    }

    @Test func `nested contexts`() throws {

      let a = A()
      let b = B()
      let c1 = Context { a }
      let c2 = Context { b }
      let context = Context {
        c1
        c2
      }

      #expect(try context.value(for: A.self) == a)
      #expect(try context.value(for: B.self) == b)
      #expect(throws: Context.ItemNotFound.self) {
        try context.value(for: C.self)
      }
    }

    @Test func `later items override prior items`() throws {

      let a1 = A()
      let a2 = A()
      let context = Context {
        a1
        a2
      }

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
