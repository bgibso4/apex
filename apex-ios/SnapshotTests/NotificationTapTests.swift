import Screens
import XCTest

/// Ben's crash of 2026-12-04 (a tapped pain check-in flashed the app and closed it): the system calls the centre's
/// delegate through Objective-C with a completion handler, and UIKit asserts that the handler comes back on the main
/// thread. These send that same message, by selector as the system does, with a real notification and response made
/// by the framework's own factories (UserNotifications is named only in Screens/Notifications: scripts/gateways.txt).
@MainActor
final class NotificationTapTests: XCTestCase {
    private typealias DidReceive =
        @convention(c) (
            AnyObject, Selector, AnyObject, AnyObject, @escaping @Sendable @convention(block) () -> Void
        ) -> Void
    private typealias WillPresent =
        @convention(c) (
            AnyObject, Selector, AnyObject, AnyObject, @escaping @Sendable @convention(block) (UInt) -> Void
        ) -> Void
    private typealias Make = @convention(c) (AnyObject, Selector, AnyObject, AnyObject) -> Unmanaged<AnyObject>
    private typealias MakeRequest =
        @convention(c) (AnyObject, Selector, NSString, AnyObject, AnyObject?) ->
        Unmanaged<AnyObject>

    private var notifications: SystemNotifications!
    private var center: AnyObject!
    private var delegateBefore: AnyObject?

    override func setUp() async throws {
        center = try Self.type("UNUserNotificationCenter").perform(NSSelectorFromString("currentNotificationCenter"))
            .takeUnretainedValue()
        delegateBefore = center.value(forKey: "delegate") as AnyObject?
        notifications = SystemNotifications()
    }

    override func tearDown() async throws {
        center.setValue(delegateBefore, forKey: "delegate")
    }

    /// A notice tapped: its handler comes back on the main thread, and the app is told where it opens.
    func testATappedNoticesHandlerComesBackOnTheMainThread() async throws {
        var opened: [String] = []
        notifications.opened = { opened.append("\($0)") }
        let selector = NSSelectorFromString(
            "userNotificationCenter:didReceiveNotificationResponse:withCompletionHandler:")
        let send = unsafeBitCast(try Self.implementation(of: notifications, selector), to: DidReceive.self)
        let response = try Self.response(to: Self.notification("pain-check-in"))

        let onMain = await withCheckedContinuation { done in
            send(notifications, selector, center, response) { done.resume(returning: Thread.isMainThread) }
        }

        XCTAssertTrue(onMain)
        XCTAssertEqual(opened, ["painCheckIn"])
    }

    /// A notice arriving with the app in front shows nothing, and its handler comes back on the main thread.
    func testANoticeInFrontShowsNothingOnTheMainThread() async throws {
        let selector = NSSelectorFromString("userNotificationCenter:willPresentNotification:withCompletionHandler:")
        let send = unsafeBitCast(try Self.implementation(of: notifications, selector), to: WillPresent.self)
        let notification = try Self.notification("rest-over")

        let (options, onMain) = await withCheckedContinuation { done in
            send(notifications, selector, center, notification) { done.resume(returning: ($0, Thread.isMainThread)) }
        }

        XCTAssertTrue(onMain)
        XCTAssertEqual(options, 0)
    }

    /// The method `object` answers `selector` with. A selector it does not answer fails the test here: the runtime would
    /// hand back its forwarder, and sending through that would crash the whole run.
    private static func implementation(of object: AnyObject, _ selector: Selector) throws -> IMP {
        let type: AnyClass = try XCTUnwrap(object_getClass(object))
        let answered = class_respondsToSelector(type, selector) ? class_getMethodImplementation(type, selector) : nil
        return try XCTUnwrap(answered, "\(type) does not answer \(selector)")
    }

    private static func type(_ name: String) throws -> AnyObject {
        try XCTUnwrap(NSClassFromString(name))
    }

    private static func notification(_ identifier: String) throws -> AnyObject {
        let content = try XCTUnwrap(try type("UNNotificationContent") as? NSObject.Type).init()
        let request = try make(
            "UNNotificationRequest", "requestWithIdentifier:content:trigger:", as: MakeRequest.self
        ) { $0($1, $2, identifier as NSString, content, nil) }
        return try make("UNNotification", "notificationWithRequest:date:", as: Make.self) {
            $0($1, $2, request, Date() as NSDate)
        }
    }

    private static func response(to notification: AnyObject) throws -> AnyObject {
        try make("UNNotificationResponse", "responseWithNotification:actionIdentifier:", as: Make.self) {
            $0($1, $2, notification, "com.apple.UNNotificationDefaultActionIdentifier" as NSString)
        }
    }

    /// A class factory of the framework's, sent by selector. These factories are private (the public types have no
    /// initialisers): a future iOS that renames one fails the test in `implementation(of:_:)`.
    private static func make<F>(
        _ name: String, _ selector: String, as _: F.Type, _ call: (F, AnyObject, Selector) -> Unmanaged<AnyObject>
    ) throws -> AnyObject {
        let factory = try type(name)
        let selector = NSSelectorFromString(selector)
        let function = unsafeBitCast(try implementation(of: factory, selector), to: F.self)
        return call(function, factory, selector).takeUnretainedValue()
    }
}
