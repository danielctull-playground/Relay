
public protocol Action {
  func perform(context: inout Context) async throws
}

// MARK: - Action.Builder

extension Action {
  public typealias Builder = ActionBuilder
}

@resultBuilder
public enum ActionBuilder {

  public static func buildPartialBlock(
    first: some Action
  ) -> some Action {
    first
  }

  public static func buildPartialBlock(
    accumulated: some Action,
    next: some Action
  ) -> some Action {
    Accumulated(accumulated, next)
  }
}
