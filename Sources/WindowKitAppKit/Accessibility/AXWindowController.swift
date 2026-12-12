import ApplicationServices
import CoreGraphics
import WindowKit

/// Reads and controls live macOS windows through Accessibility.
@MainActor
public struct AXWindowController: WindowControlling, WindowRoleProviding {
  private let access: AXWindowAccess
  private let roleResolver = WindowRoleResolver()

  /// Creates a controller backed by the system-wide Accessibility element.
  public init() {
    access = .live()
  }

  init(
    accessibilityClient: AXClient = .live,
    systemWideElement: AXUIElement,
    applicationChecker: any RunningApplicationChecking =
      NSRunningApplicationChecker(),
    windowListProvider: any WindowListProviding = SystemWindowListProvider()
  ) {
    access = AXWindowAccess(
      accessibilityClient: accessibilityClient,
      systemWideElement: systemWideElement,
      applicationChecker: applicationChecker,
      windowListProvider: windowListProvider
    )
  }

  /// Returns the current frame of the target window.
  /// Coordinates start at the primary display's top-left, with y increasing downward.
  public func frame(for target: WindowTarget) throws -> CGRect {
    try access.withWindow(for: target, operation: .readFrame) { window, client in
      let position = try client.attributeCGPoint(.position, of: window)
      let size = try client.attributeCGSize(.size, of: window)
      return CGRect(origin: position, size: size)
    }
  }

  /// Sets the frame of the target window.
  /// Uses the same top-left-origin Accessibility coordinates as ``frame(for:)``.
  public func setFrame(_ frame: CGRect, for target: WindowTarget) throws {
    try access.withWindow(for: target, operation: .setFrame) { window, client in
      let standardizedFrame = frame.standardized
      let positionValue = try standardizedFrame.origin.axValue(using: client)
      let sizeValue = try standardizedFrame.size.axValue(using: client)

      try client.setAttributeValue(.position, value: positionValue, on: window)
      try client.setAttributeValue(.size, value: sizeValue, on: window)
    }
  }

  /// Returns the current app-facing state for the target window.
  public func state(for target: WindowTarget) throws -> WindowState {
    try access.withWindow(for: target, operation: .readState) { window, client in
      let isMinimized = try client.attributeBool(.minimized, of: window)
      let isFullScreen = try client.attributeBool(.fullScreen, of: window)
      return WindowState(isMinimized: isMinimized, isFullScreen: isFullScreen)
    }
  }

  /// Sets the target window's minimized state.
  public func setMinimized(_ target: WindowTarget, isMinimized: Bool) throws {
    try access.withWindow(for: target, operation: .setMinimized) { window, client in
      try client.setAttributeBool(.minimized, value: isMinimized, on: window)
    }
  }

  /// Sets the target window's full-screen state.
  public func setFullScreen(_ target: WindowTarget, isFullScreen: Bool) throws {
    try access.withWindow(for: target, operation: .setFullScreen) { window, client in
      try client.setAttributeBool(.fullScreen, value: isFullScreen, on: window)
    }
  }

  /// Raises the target window above other windows when the system allows it.
  public func raise(_ target: WindowTarget) throws {
    try access.withWindow(for: target, operation: .raise) { window, client in
      try client.performAction(.raise, on: window)
    }
  }

  /// Lowers the target window when the system exposes the Accessibility action.
  public func lower(_ target: WindowTarget) throws {
    try access.withWindow(for: target, operation: .lower) { window, client in
      try client.performAction(.lower, on: window)
    }
  }

  /// Returns the app-facing role classification for the target window.
  public func role(for target: WindowTarget) throws -> WindowRole {
    try access.withWindow(for: target, operation: .readRole) { window, client in
      let accessibilityRole = try client.attributeString(.role, of: window)
      let accessibilitySubrole = try client.attributeString(.subrole, of: window)
      return roleResolver.resolve(
        accessibilityRole: accessibilityRole,
        accessibilitySubrole: accessibilitySubrole
      )
    }
  }
}
