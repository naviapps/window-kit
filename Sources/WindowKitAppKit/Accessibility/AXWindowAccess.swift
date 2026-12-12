import ApplicationServices
import WindowKit

@MainActor
struct AXWindowAccess {
  private let accessibilityClient: AXClient
  private let resolver: AXWindowElementResolver

  static func live() -> AXWindowAccess {
    let accessibilityClient = AXClient.live
    return AXWindowAccess(
      accessibilityClient: accessibilityClient,
      resolver: AXWindowElementResolver(accessibilityClient: accessibilityClient)
    )
  }

  init(
    accessibilityClient: AXClient = .live,
    systemWideElement: AXUIElement,
    applicationChecker: any RunningApplicationChecking =
      NSRunningApplicationChecker(),
    windowListProvider: any WindowListProviding = SystemWindowListProvider()
  ) {
    self.init(
      accessibilityClient: accessibilityClient,
      resolver: AXWindowElementResolver(
        accessibilityClient: accessibilityClient,
        systemWideElement: systemWideElement,
        applicationChecker: applicationChecker,
        windowListProvider: windowListProvider
      )
    )
  }

  private init(accessibilityClient: AXClient, resolver: AXWindowElementResolver) {
    self.accessibilityClient = accessibilityClient
    self.resolver = resolver
  }

  func withWindow<Value>(
    for target: WindowTarget,
    operation: WindowAccessibilityOperation,
    _ body: (AXUIElement, AXClient) throws -> Value
  ) throws -> Value {
    do {
      let window = try resolver.windowElement(for: target)
      return try body(window, accessibilityClient)
    } catch let error as AXWindowError {
      throw error.windowAccessibilityError(for: operation)
    }
  }
}
