
struct Accumulated<A: Action, B: Action>: Action {

  private let a: A
  private let b: B

  init(_ a: A, _ b: B) {
    self.a = a
    self.b = b
  }

  func perform(context: inout Context) async throws {
    try await a.perform(context: &context)
    try await b.perform(context: &context)
  }
}
