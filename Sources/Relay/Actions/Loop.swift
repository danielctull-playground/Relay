
public struct Loop<A: Action> {

  private let action: A
  private let predicate: (Context) throws -> Bool

  public init(
    @Action.Builder _ action: () -> A,
    while predicate: @escaping (Context) throws -> Bool
  ) {
    self.action = action()
    self.predicate = predicate
  }
}

extension Loop {

  public init<Item: Context.Item>(
    until type: Item.Type,
    @Action.Builder _ action: () -> A
  ) {
    self.init(action) { (try? $0.value(for: type)) == nil }
  }
}

extension Loop: Action {

  public func perform(context: inout Context) async throws {
    while try predicate(context) {
      try await action.perform(context: &context)
    }
  }
}
