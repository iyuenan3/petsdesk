import AppKit
import PetsDeskCore
import QuartzCore

@MainActor
final class DesktopPetRuntime: NSObject {
  private static let inactivityDefaultsKey = "userInactiveDelaySeconds"

  private lazy var displayCoordinator = DisplayCoordinator(
    interactionDelegate: self
  )
  private var world: SimulationWorld?
  private var modeCoordinator: PetModeCoordinator?
  private var activityMonitor: UserActivityMonitor
  private var displayLink: CADisplayLink?
  private var lastFrameTime: TimeInterval?
  private var screenChangeObserver: NSObjectProtocol?
  private var activeSpaceObserver: NSObjectProtocol?
  private var reminderReturnTimes: [String: TimeInterval] = [:]
  private var activePropKind: PropKind?
  private var propFollowsPointer = false
  private var propPlacementMonitor: Any?
  private var isSuspended = false
  private var frameCadence: FrameCadence?
  private var hideSelfTestTimer: Timer?
  private var hideSelfTestLastTick: TimeInterval?
  private var performanceSampleStartedAt: TimeInterval?
  private var performanceFrameCount = 0
  private let freezeWorldForInputTest =
    ProcessInfo.processInfo.environment["PETSDESK_TEST_FREEZE_WORLD"] == "1"
  private let runInputSelfTest =
    ProcessInfo.processInfo.environment["PETSDESK_SELF_TEST_INPUT"] == "1"
  private let runHideSelfTest =
    ProcessInfo.processInfo.environment["PETSDESK_SELF_TEST_HIDE"] == "1"
  private let debugInput =
    ProcessInfo.processInfo.environment["PETSDESK_DEBUG_INPUT"] == "1"
  private let debugLifecycle =
    ProcessInfo.processInfo.environment["PETSDESK_DEBUG_LIFECYCLE"] == "1"
  private let debugPerformance =
    ProcessInfo.processInfo.environment["PETSDESK_DEBUG_PERFORMANCE"] == "1"
  private let startHiddenForPerformanceTest =
    ProcessInfo.processInfo.environment["PETSDESK_TEST_START_HIDDEN"] == "1"
  private let usePNGRenderer =
    ProcessInfo.processInfo.environment["PETSDESK_PNG_RENDERER"] == "1"
  private let forcedUserActivity: UserActivityLevel? = {
    switch ProcessInfo.processInfo.environment["PETSDESK_TEST_ACTIVITY"] {
    case "active":
      .active
    case "inactive":
      .inactive
    default:
      nil
    }
  }()

  override init() {
    let stored = UserDefaults.standard.double(
      forKey: Self.inactivityDefaultsKey
    )
    activityMonitor = UserActivityMonitor(
      inactivityDelaySeconds: stored > 0 ? stored : 300
    )
    super.init()
  }

  var inactivityDelaySeconds: TimeInterval {
    activityMonitor.inactivityDelaySeconds
  }

  var focusIsActive: Bool {
    modeCoordinator?.focusSession.isActive == true
  }

  var modeStatusText: String {
    guard let startedAt = modeCoordinator?.focusSession.startedAt else {
      return "自由模式"
    }
    let minutes = max(
      0,
      Int((ProcessInfo.processInfo.systemUptime - startedAt) / 60)
    )
    return "专注计时中 · \(minutes) 分钟"
  }

  func start() {
    let displays = displayCoordinator.reconcileScreens()
    let household = loadConfiguredHousehold()
    let pets: [SimulatedPet]
    let relations: [PetRelation]

    if let household {
      if usePNGRenderer {
        displayCoordinator.configureImageAssets(from: household.pets)
      }
      pets = HouseholdSimulationFactory.makePets(
        from: household,
        displays: displays
      )
      relations = household.relations.relations
    } else {
      pets = PlaceholderHouseholdFactory.makeNinePets(
        displays: displays
      )
      relations = []
    }

    world = SimulationWorld(
      pets: pets,
      displays: displays,
      relations: relations
    )
    modeCoordinator = PetModeCoordinator(petIDs: pets.map(\.id))
    if startHiddenForPerformanceTest {
      let now = ProcessInfo.processInfo.systemUptime
      world?.hideAll()
      modeCoordinator?.hideAll(at: now)
    }
    renderNow()
    if runInputSelfTest {
      displayCoordinator.runInputSelfTest()
    }
    if runHideSelfTest {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
        self.hideAll()
        self.startHideSelfTestTimer()
      }
    }
    installDisplayLink()
    screenChangeObserver = NotificationCenter.default.addObserver(
      forName: NSApplication.didChangeScreenParametersNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      MainActor.assumeIsolated {
        self?.screensDidChange()
      }
    }
    activeSpaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.activeSpaceDidChangeNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      MainActor.assumeIsolated {
        self?.activeSpaceDidChange()
      }
    }
    DistributedNotificationCenter.default().addObserver(
      self,
      selector: #selector(screenDidLock),
      name: Notification.Name("com.apple.screenIsLocked"),
      object: nil
    )
    DistributedNotificationCenter.default().addObserver(
      self,
      selector: #selector(screenDidUnlock),
      name: Notification.Name("com.apple.screenIsUnlocked"),
      object: nil
    )
    NSWorkspace.shared.notificationCenter.addObserver(
      self,
      selector: #selector(systemWillSleep),
      name: NSWorkspace.willSleepNotification,
      object: nil
    )
    NSWorkspace.shared.notificationCenter.addObserver(
      self,
      selector: #selector(systemDidWake),
      name: NSWorkspace.didWakeNotification,
      object: nil
    )
  }

  func stop() {
    hideSelfTestTimer?.invalidate()
    hideSelfTestTimer = nil
    displayLink?.invalidate()
    displayLink = nil
    if let screenChangeObserver {
      NotificationCenter.default.removeObserver(screenChangeObserver)
    }
    screenChangeObserver = nil
    if let activeSpaceObserver {
      NSWorkspace.shared.notificationCenter.removeObserver(activeSpaceObserver)
    }
    activeSpaceObserver = nil
    DistributedNotificationCenter.default().removeObserver(self)
    NSWorkspace.shared.notificationCenter.removeObserver(self)
    removePropPlacementMonitor()
    displayCoordinator.stop()
  }

  func hideAll() {
    let now = ProcessInfo.processInfo.systemUptime
    modeCoordinator?.hideAll(at: now)
    world?.beginHideAll(at: now)
    reminderReturnTimes.removeAll()
    renderNow()
  }

  func showAll() {
    let now = ProcessInfo.processInfo.systemUptime
    modeCoordinator?.showAll()
    world?.beginShowAll(at: now)
    reminderReturnTimes.removeAll()
    renderNow()
  }

  func setInactivityDelay(seconds: TimeInterval) {
    activityMonitor.inactivityDelaySeconds = seconds
    UserDefaults.standard.set(
      activityMonitor.inactivityDelaySeconds,
      forKey: Self.inactivityDefaultsKey
    )
  }

  func activateProp(_ kind: PropKind?) {
    removePropPlacementMonitor()
    activePropKind = kind
    propFollowsPointer = false
    guard let kind else {
      world?.clearProp()
      renderNow()
      return
    }

    switch kind {
    case .laser, .catWand:
      propFollowsPointer = true
      updatePointerFollowingProp()
    case .frisbee, .treat:
      world?.clearProp()
      propPlacementMonitor = NSEvent.addGlobalMonitorForEvents(
        matching: .leftMouseDown
      ) { [weak self] _ in
        Task { @MainActor [weak self] in
          self?.placeFixedPropAtPointer()
        }
      }
    }
    renderNow()
  }

  @objc
  private func displayLinkDidFire(_ link: CADisplayLink) {
    guard !isSuspended else {
      return
    }
    let now = ProcessInfo.processInfo.systemUptime
    let delta = min(0.1, max(0, now - (lastFrameTime ?? now)))
    lastFrameTime = now

    if var coordinator = modeCoordinator {
      let reminders = coordinator.remindersDue(
        at: now,
        orderedPetIDs: coordinator.petIDs.shuffled()
      )
      for reminder in reminders {
        for (index, petID) in reminder.petIDs.enumerated() {
          coordinator.reveal(petID)
          reminderReturnTimes[petID] = now + 90 + Double(index * 12)
        }
        world?.releaseReminder(petIDs: reminder.petIDs, now: now)
      }
      modeCoordinator = coordinator
    }

    returnExpiredReminderPets(now: now)
    if propFollowsPointer {
      updatePointerFollowingProp()
    }
    let userActivity = forcedUserActivity ?? activityMonitor.currentLevel()
    if !freezeWorldForInputTest {
      world?.tick(
        now: now,
        deltaTime: delta,
        userActivity: userActivity
      )
    }
    updateFrameCadence(userActivity: userActivity)
    renderNow()
    recordPerformanceFrame(now: now, userActivity: userActivity)
  }

  private func installDisplayLink() {
    displayLink?.invalidate()
    guard let screen = NSScreen.main ?? NSScreen.screens.first else {
      return
    }
    let link = screen.displayLink(
      target: self,
      selector: #selector(displayLinkDidFire(_:))
    )
    link.preferredFrameRateRange = CAFrameRateRange(
      minimum: 12,
      maximum: 60,
      preferred: 30
    )
    link.add(to: .main, forMode: .common)
    displayLink = link
    frameCadence = nil
  }

  private func startHideSelfTestTimer() {
    displayLink?.isPaused = true
    hideSelfTestLastTick = ProcessInfo.processInfo.systemUptime
    hideSelfTestTimer?.invalidate()
    hideSelfTestTimer = Timer.scheduledTimer(
      timeInterval: 1.0 / 60.0,
      target: self,
      selector: #selector(hideSelfTestTimerDidFire(_:)),
      userInfo: nil,
      repeats: true
    )
  }

  @objc
  private func hideSelfTestTimerDidFire(_ timer: Timer) {
    let now = ProcessInfo.processInfo.systemUptime
    let delta = min(
      0.1,
      max(0, now - (hideSelfTestLastTick ?? now))
    )
    hideSelfTestLastTick = now
    world?.tick(
      now: now,
      deltaTime: delta,
      userActivity: .active
    )
    renderNow()

    let allHidden =
      world?.pets.allSatisfy {
        if case .hidden = $0.presentation {
          return true
        }
        return false
      } == true
    if allHidden {
      timer.invalidate()
      hideSelfTestTimer = nil
      hideSelfTestLastTick = nil
      if debugInput {
        print("pet-hide self-test complete")
      }
    }
  }

  private func screensDidChange() {
    let displays = displayCoordinator.reconcileScreens()
    world?.updateDisplays(displays)
    installDisplayLink()
    renderNow()
  }

  private func activeSpaceDidChange() {
    guard debugLifecycle else {
      return
    }
    print(
      "pet-lifecycle active-space-changed "
        + displayCoordinator.spaceDiagnosticSummary()
    )
    fflush(stdout)
  }

  @objc
  private func screenDidLock() {
    suspend()
  }

  @objc
  private func screenDidUnlock() {
    resume()
  }

  @objc
  private func systemWillSleep() {
    suspend()
  }

  @objc
  private func systemDidWake() {
    resume()
  }

  private func suspend() {
    guard !isSuspended else {
      return
    }
    isSuspended = true
    let now = ProcessInfo.processInfo.systemUptime
    modeCoordinator?.pauseFocus(at: now)
    displayLink?.isPaused = true
    displayCoordinator.setVisible(false)
  }

  private func resume() {
    guard isSuspended else {
      return
    }
    isSuspended = false
    let now = ProcessInfo.processInfo.systemUptime
    modeCoordinator?.resumeFocus(at: now)
    lastFrameTime = nil
    displayCoordinator.setVisible(true)
    displayLink?.isPaused = false
  }

  private func renderNow() {
    if let world {
      displayCoordinator.render(
        world.pets,
        prop: world.activeProp
      )
    }
  }

  private func updateFrameCadence(userActivity: UserActivityLevel) {
    let allAtEdge =
      world?.pets.allSatisfy {
        if case .hidden = $0.presentation {
          return true
        }
        return false
      } == true
    let next: FrameCadence
    if propFollowsPointer {
      next = .playful
    } else if allAtEdge {
      next = .edgeRest
    } else if userActivity == .inactive {
      next = .playful
    } else {
      next = .calm
    }
    guard next != frameCadence else {
      return
    }
    frameCadence = next
    displayLink?.preferredFrameRateRange = next.range
    if debugPerformance {
      print(
        "pet-performance cadence=\(next.label) "
          + "preferred-fps=\(Int(next.range.preferred ?? 0))"
      )
      fflush(stdout)
    }
  }

  private func recordPerformanceFrame(
    now: TimeInterval,
    userActivity: UserActivityLevel
  ) {
    guard debugPerformance else {
      return
    }
    performanceFrameCount += 1
    guard let startedAt = performanceSampleStartedAt else {
      performanceSampleStartedAt = now
      return
    }
    let elapsed = now - startedAt
    guard elapsed >= 5 else {
      return
    }
    let measuredFPS = Double(performanceFrameCount) / elapsed
    print(
      "pet-performance sample cadence=\(frameCadence?.label ?? "unknown") "
        + "activity=\(userActivity) frames=\(performanceFrameCount) "
        + "seconds=\(String(format: "%.2f", elapsed)) "
        + "measured-fps=\(String(format: "%.2f", measuredFPS))"
    )
    fflush(stdout)
    performanceSampleStartedAt = now
    performanceFrameCount = 0
  }

  private func updatePointerFollowingProp() {
    guard let kind = activePropKind,
      let location = displayCoordinator.location(
        for: NSEvent.mouseLocation
      )
    else {
      return
    }
    world?.placeProp(
      kind,
      at: location.localPoint,
      displayID: location.displayID
    )
  }

  private func placeFixedPropAtPointer() {
    guard let kind = activePropKind,
      let location = displayCoordinator.location(
        for: NSEvent.mouseLocation
      )
    else {
      return
    }
    world?.placeProp(
      kind,
      at: location.localPoint,
      displayID: location.displayID
    )
    removePropPlacementMonitor()
    renderNow()
  }

  private func removePropPlacementMonitor() {
    if let propPlacementMonitor {
      NSEvent.removeMonitor(propPlacementMonitor)
    }
    propPlacementMonitor = nil
  }

  private func returnExpiredReminderPets(now: TimeInterval) {
    let expired =
      reminderReturnTimes
      .filter { $0.value <= now }
      .map(\.key)
    for (index, petID) in expired.enumerated() {
      guard world?.pet(petID)?.presentation == .active else {
        reminderReturnTimes.removeValue(forKey: petID)
        continue
      }
      let edge: HiddenEdge = index.isMultiple(of: 2) ? .left : .right
      world?.hide(petID: petID, at: edge)
      modeCoordinator?.hide(petID, at: now)
      reminderReturnTimes.removeValue(forKey: petID)
    }
  }

  private func loadConfiguredHousehold() -> LoadedHouseholdPackage? {
    guard
      let path = ProcessInfo.processInfo.environment[
        "PETSDESK_HOUSEHOLD"
      ], !path.isEmpty
    else {
      return nil
    }

    do {
      let importResult = try HouseholdPackageLoader().loadRecovering(
        from: URL(fileURLWithPath: path, isDirectory: true)
      )
      var package = importResult.package
      for rejected in importResult.rejectedPets {
        FileHandle.standardError.write(
          Data(
            "已跳过宠物 \(rejected.reference.id)：\(rejected.reason)\n".utf8
          )
        )
      }
      if let overrides = loadBehaviorOverrides() {
        package = BehaviorOverrideMerger().apply(
          overrides,
          to: package
        )
      }
      let report = HouseholdPackageValidator().validate(package)
      guard report.isValid else {
        let details = report.errors.map {
          "\($0.path ?? "package"): \($0.message)"
        }
        FileHandle.standardError.write(
          Data(
            ("家庭包校验失败：\n" + details.joined(separator: "\n") + "\n")
              .utf8
          )
        )
        return nil
      }
      return package
    } catch {
      FileHandle.standardError.write(
        Data("家庭包加载失败：\(error.localizedDescription)\n".utf8)
      )
      return nil
    }
  }

  private func loadBehaviorOverrides() -> HouseholdBehaviorOverrides? {
    let environmentPath = ProcessInfo.processInfo.environment[
      "PETSDESK_OVERRIDES"
    ]
    let url: URL
    if let environmentPath, !environmentPath.isEmpty {
      url = URL(fileURLWithPath: environmentPath)
    } else {
      guard
        let applicationSupport = FileManager.default.urls(
          for: .applicationSupportDirectory,
          in: .userDomainMask
        ).first
      else {
        return nil
      }
      url =
        applicationSupport
        .appendingPathComponent("petsdesk", isDirectory: true)
        .appendingPathComponent("overrides.json")
    }

    guard FileManager.default.fileExists(atPath: url.path) else {
      return nil
    }
    do {
      let overrides = try JSONDecoder().decode(
        HouseholdBehaviorOverrides.self,
        from: Data(contentsOf: url)
      )
      guard overrides.schema == 1 else {
        FileHandle.standardError.write(
          Data("本地覆盖 schema 不受支持：\(overrides.schema)\n".utf8)
        )
        return nil
      }
      return overrides
    } catch {
      FileHandle.standardError.write(
        Data("本地覆盖加载失败：\(error.localizedDescription)\n".utf8)
      )
      return nil
    }
  }
}

private enum FrameCadence {
  case edgeRest
  case calm
  case playful

  var range: CAFrameRateRange {
    switch self {
    case .edgeRest:
      CAFrameRateRange(minimum: 1, maximum: 5, preferred: 2)
    case .calm:
      CAFrameRateRange(minimum: 8, maximum: 30, preferred: 18)
    case .playful:
      CAFrameRateRange(minimum: 20, maximum: 60, preferred: 30)
    }
  }

  var label: String {
    switch self {
    case .edgeRest:
      "edge-rest"
    case .calm:
      "calm"
    case .playful:
      "playful"
    }
  }
}

extension DesktopPetRuntime: PetInteractionDelegate {
  func didBeginDragging(petID: String) {
    if debugInput {
      print("pet-action begin-drag \(petID)")
    }
    modeCoordinator?.reveal(petID)
    reminderReturnTimes.removeValue(forKey: petID)
    world?.beginDragging(petID: petID)
  }

  func didDrag(petID: String, centerInScreen: NSPoint) {
    if debugInput {
      print(
        "pet-action drag \(petID) \(Int(centerInScreen.x)),\(Int(centerInScreen.y))"
      )
    }
    guard
      let location = displayCoordinator.location(
        for: centerInScreen
      )
    else {
      return
    }
    world?.drag(
      petID: petID,
      to: location.localPoint,
      displayID: location.displayID
    )
    renderNow()
  }

  func didFinishDragging(petID: String, centerInScreen: NSPoint) {
    if debugInput {
      print(
        "pet-action finish-drag \(petID) \(Int(centerInScreen.x)),\(Int(centerInScreen.y))"
      )
    }
    guard
      let location = displayCoordinator.location(
        for: centerInScreen
      )
    else {
      return
    }
    let edge = displayCoordinator.hiddenEdge(
      for: location.localPoint,
      displayID: location.displayID
    )
    let now = ProcessInfo.processInfo.systemUptime
    world?.finishDragging(
      petID: petID,
      at: location.localPoint,
      displayID: location.displayID,
      hiddenAt: edge,
      now: now
    )
    if edge != nil {
      modeCoordinator?.hide(petID, at: now)
    }
    renderNow()
  }

  func didPet(petID: String) {
    if debugInput {
      print("pet-action pet \(petID)")
    }
    reminderReturnTimes.removeValue(forKey: petID)
    world?.respondToPetting(
      petID: petID,
      now: ProcessInfo.processInfo.systemUptime
    )
    renderNow()
  }
}
