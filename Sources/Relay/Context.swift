
/// Stores a set of items.
public struct Context {
  private let item: (ItemType) -> any Item?
}

extension Context {

  public init(@Builder _ build: () -> Context) {
    self = build()
  }
}

extension Context {
  public static var empty: Context {
    Context { _ in return nil }
  }
}

extension Context {

  /// Retrieve an item of the given type if it exists.
  public func value<Item: Context.Item>(for type: Item.Type) throws -> Item {
    let type = ItemType(type)
    guard let value = item(type) else { throw ItemNotFound(type: type) }
    return value as! Item
  }

  public mutating func append(_ item: some Item) {
    self = Context {
      self
      item
    }
  }
}

extension Context {

  public struct ItemNotFound: Error {
    fileprivate let type: ItemType
  }
}

// MARK: - Context.Item

extension Context {

  /// An item that can be stored in the context.
  public protocol Item {}
}

// MARK: - Context.Item

/// Used to wrap a specific `Context.Item.Type`.
private struct ItemType {
  private let identifier: ObjectIdentifier
  fileprivate init(_ type: (some Context.Item).Type) {
    identifier = ObjectIdentifier(type)
  }
}

extension ItemType {
  static func ~=(pattern: (some Context.Item).Type, value: ItemType) -> Bool {
    value.identifier == ObjectIdentifier(pattern)
  }
}

// MARK: - Context.Builder

extension Context {

  @resultBuilder
  public enum Builder {

    public static func buildExpression(
      _ expression: some Item
    ) -> Context {
      Context(expression)
    }

    public static func buildExpression(
      _ expression: Context
    ) -> Context {
      expression
    }

    public static func buildPartialBlock(first: Context) -> Context {
      first
    }

    public static func buildPartialBlock(
      accumulated: Context,
      next: Context
    ) -> Context {
      Context(accumulated, next)
    }
  }
}

// MARK: - Context Initialisers

extension Context {

  init<Item: Context.Item>(_ item: Item) {
    self.init { type in
      switch type {
      case Item.self: item
      default: nil
      }
    }
  }

  private init(_ lhs: Self, _ rhs: Self) {
    self.init { type in
      switch rhs.item(type) {
      case .some(let item): item
      case .none: lhs.item(type)
      }
    }
  }
}
