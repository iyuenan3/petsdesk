import Foundation

public struct FocusSchedule: Equatable, Sendable {
  public var firstReminderDelay: TimeInterval
  public var recurringReminderInterval: TimeInterval
  public var maximumJitter: TimeInterval
  public var maximumParticipants: Int

  public init(
    firstReminderDelay: TimeInterval = 40 * 60,
    recurringReminderInterval: TimeInterval = 20 * 60,
    maximumJitter: TimeInterval = 90,
    maximumParticipants: Int = 9
  ) {
    self.firstReminderDelay = max(0, firstReminderDelay)
    self.recurringReminderInterval = max(1, recurringReminderInterval)
    self.maximumJitter = max(0, maximumJitter)
    self.maximumParticipants = max(1, maximumParticipants)
  }
}

public struct FocusReminder: Equatable, Sendable {
  public var round: Int
  public var petIDs: [String]
  public var scheduledAt: TimeInterval

  public init(round: Int, petIDs: [String], scheduledAt: TimeInterval) {
    self.round = round
    self.petIDs = petIDs
    self.scheduledAt = scheduledAt
  }
}

public struct FocusSession: Equatable, Sendable {
  public private(set) var startedAt: TimeInterval?
  public private(set) var nextReminderAt: TimeInterval?
  public private(set) var completedReminderCount: Int = 0
  public private(set) var pausedAt: TimeInterval?
  public var schedule: FocusSchedule

  public init(schedule: FocusSchedule = FocusSchedule()) {
    self.schedule = schedule
  }

  public var isActive: Bool {
    startedAt != nil
  }

  public var isPaused: Bool {
    pausedAt != nil
  }

  public mutating func start(at time: TimeInterval) {
    guard !isActive else {
      return
    }
    startedAt = time
    completedReminderCount = 0
    pausedAt = nil
    nextReminderAt =
      time
      + schedule.firstReminderDelay
      + jitter(forRound: 1)
  }

  public mutating func stop() {
    startedAt = nil
    nextReminderAt = nil
    completedReminderCount = 0
    pausedAt = nil
  }

  public mutating func pause(at time: TimeInterval) {
    guard isActive, pausedAt == nil else {
      return
    }
    pausedAt = time
  }

  public mutating func resume(at time: TimeInterval) {
    guard let pausedAt else {
      return
    }
    let pausedDuration = max(0, time - pausedAt)
    if let startedAt {
      self.startedAt = startedAt + pausedDuration
    }
    if let nextReminderAt {
      self.nextReminderAt = nextReminderAt + pausedDuration
    }
    self.pausedAt = nil
  }

  public mutating func remindersDue(
    at time: TimeInterval,
    orderedPetIDs: [String]
  ) -> [FocusReminder] {
    guard isActive, !isPaused, !orderedPetIDs.isEmpty else {
      return []
    }

    var reminders: [FocusReminder] = []
    while let dueAt = nextReminderAt, time >= dueAt {
      completedReminderCount += 1
      let count = min(
        completedReminderCount,
        schedule.maximumParticipants,
        orderedPetIDs.count
      )
      let offset = (completedReminderCount - 1) % orderedPetIDs.count
      let rotated =
        Array(orderedPetIDs[offset...])
        + Array(orderedPetIDs[..<offset])
      reminders.append(
        FocusReminder(
          round: completedReminderCount,
          petIDs: Array(rotated.prefix(count)),
          scheduledAt: dueAt
        )
      )
      nextReminderAt =
        dueAt
        + schedule.recurringReminderInterval
        + jitter(forRound: completedReminderCount + 1)
    }
    return reminders
  }

  private func jitter(forRound round: Int) -> TimeInterval {
    guard schedule.maximumJitter > 0 else {
      return 0
    }
    var value = UInt64(truncatingIfNeeded: round)
    value &+= 0x9E37_79B9_7F4A_7C15
    value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
    value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
    value ^= value >> 31
    let unit = Double(value % 10_001) / 10_000
    return (unit * 2 - 1) * schedule.maximumJitter
  }
}

public struct PetModeCoordinator: Equatable, Sendable {
  public let petIDs: [String]
  public private(set) var hiddenPetIDs: Set<String>
  public private(set) var focusSession: FocusSession

  public init(
    petIDs: [String],
    schedule: FocusSchedule = FocusSchedule()
  ) {
    self.petIDs = petIDs
    hiddenPetIDs = []
    focusSession = FocusSession(schedule: schedule)
  }

  public var allPetsHidden: Bool {
    !petIDs.isEmpty && hiddenPetIDs.isSuperset(of: petIDs)
  }

  public mutating func hideAll(at time: TimeInterval) {
    hiddenPetIDs = Set(petIDs)
    focusSession.start(at: time)
  }

  public mutating func hide(_ petID: String, at time: TimeInterval) {
    guard petIDs.contains(petID) else {
      return
    }
    let wasAllHidden = allPetsHidden
    hiddenPetIDs.insert(petID)
    if !wasAllHidden && allPetsHidden {
      focusSession.start(at: time)
    }
  }

  public mutating func reveal(_ petID: String) {
    hiddenPetIDs.remove(petID)
  }

  public mutating func showAll() {
    hiddenPetIDs.removeAll()
    focusSession.stop()
  }

  public mutating func remindersDue(
    at time: TimeInterval,
    orderedPetIDs: [String]? = nil
  ) -> [FocusReminder] {
    focusSession.remindersDue(
      at: time,
      orderedPetIDs: orderedPetIDs ?? petIDs
    )
  }

  public mutating func pauseFocus(at time: TimeInterval) {
    focusSession.pause(at: time)
  }

  public mutating func resumeFocus(at time: TimeInterval) {
    focusSession.resume(at: time)
  }
}
