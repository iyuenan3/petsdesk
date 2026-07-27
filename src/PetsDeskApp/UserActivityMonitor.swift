import CoreGraphics
import Foundation
import PetsDeskCore

struct UserActivityMonitor {
  var policy: UserActivityPolicy

  init(inactivityDelaySeconds: TimeInterval) {
    policy = UserActivityPolicy(
      inactivityDelaySeconds: inactivityDelaySeconds
    )
  }

  var inactivityDelaySeconds: TimeInterval {
    get { policy.inactivityDelaySeconds }
    set {
      policy = UserActivityPolicy(inactivityDelaySeconds: newValue)
    }
  }

  func currentLevel() -> UserActivityLevel {
    policy.level(forIdleSeconds: idleSeconds())
  }

  func idleSeconds() -> TimeInterval {
    let eventTypes: [CGEventType] = [
      .keyDown,
      .mouseMoved,
      .leftMouseDown,
      .rightMouseDown,
      .otherMouseDown,
      .scrollWheel,
    ]
    return
      eventTypes
      .map {
        CGEventSource.secondsSinceLastEventType(
          .combinedSessionState,
          eventType: $0
        )
      }
      .min() ?? 0
  }
}
