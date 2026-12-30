
extension Action {

  public func `catch`<E: Error>(
    _ type: E.Type,
    perform handler: @escaping (E, inout Context) -> Void = { _, _ in }
  ) -> some Action {
    Catch(action: self, handler: handler)
  }
}

private struct Catch<E: Error, A: Action>: Action {

  let action: A
  let handler: (E, inout Context) -> Void

  func perform(context: inout Context) async throws {
    do {
      try await action.perform(context: &context)
    } catch let error as E {
      handler(error, &context)
    }
  }
}
