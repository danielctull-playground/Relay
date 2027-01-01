
extension Action {

  public func convert<Old: Context.Item, New: Context.Item>(
    _ type: Old.Type,
    _ convert: @escaping (Old) -> New
  ) -> some Action {
    Convert(action: self, type: type, convert: convert)
  }
}

private struct Convert<A: Action, Old: Context.Item, New: Context.Item>: Action {

  let action: A
  let type: Old.Type
  let convert: (Old) -> New

  func perform(context: inout Context) async throws {
    try await action.perform(context: &context)
    if let old = try? context.value(for: type) {
      context.append(convert(old))
    }
  }
}
