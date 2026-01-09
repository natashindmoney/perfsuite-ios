//
//  ConfigTests.swift
//  PerformanceSuite-Tests
//
//  Created by Gleb Tarasov on 28/01/2022.
//

import XCTest

@testable import PerformanceSuite

class ConfigTests: XCTestCase {

    func testSingleOptions() throws {
        let watchdogTerminationsStub = WatchdogTerminationsReceiverStub()
        var config: Config = [.watchdogTerminations(watchdogTerminationsStub)]
        XCTAssertNotNil(config.watchdogTerminationsReceiver)
        XCTAssert(config.watchdogTerminationsReceiver === watchdogTerminationsStub)
        XCTAssertNil(config.hangsReceiver)

        let hangsStub = HangsReceiverStub()
        config = [.hangs(hangsStub)]
        XCTAssertNil(config.watchdogTerminationsReceiver)
        XCTAssertNotNil(config.hangsReceiver)
        XCTAssert(config.hangsReceiver === hangsStub)
    }

    func testMultipleOptions() throws {
        let watchdogTerminationsStub = WatchdogTerminationsReceiverStub()
        let hangsStub = HangsReceiverStub()
        let renderingStub = RenderingMetricsReceiverStub()
        let appRenderingStub = AppRenderingMetricsReceiverStub()
        let ttiStub = TTIMetricsReceiverStub()

        var config: Config = [.watchdogTerminations(watchdogTerminationsStub), .hangs(hangsStub), .screenLevelTTI(ttiStub)]
        XCTAssert(config.watchdogTerminationsReceiver === watchdogTerminationsStub)
        XCTAssert(config.hangsReceiver === hangsStub)
        XCTAssert(config.screenTTIReceiver === ttiStub)
        XCTAssertNil(config.appRenderingReceiver)
        XCTAssertNil(config.screenRenderingReceiver)
        XCTAssertFalse(config.renderingEnabled)

        config = [.watchdogTerminations(watchdogTerminationsStub), .hangs(hangsStub), .screenLevelTTI(ttiStub), .screenLevelRendering(renderingStub)]
        XCTAssert(config.watchdogTerminationsReceiver === watchdogTerminationsStub)
        XCTAssert(config.hangsReceiver === hangsStub)
        XCTAssert(config.screenTTIReceiver === ttiStub)
        XCTAssertNil(config.appRenderingReceiver)
        XCTAssert(config.screenRenderingReceiver === renderingStub)
        XCTAssertNil(config.screenRenderingConfiguration?.reportingPeriod)
        XCTAssertTrue(config.renderingEnabled)

        config = [
            .watchdogTerminations(watchdogTerminationsStub), .hangs(hangsStub), .screenLevelTTI(ttiStub), .screenLevelRendering(renderingStub),
            .appLevelRendering(appRenderingStub),
        ]
        XCTAssert(config.watchdogTerminationsReceiver === watchdogTerminationsStub)
        XCTAssert(config.hangsReceiver === hangsStub)
        XCTAssert(config.screenTTIReceiver === ttiStub)
        XCTAssert(config.appRenderingReceiver === appRenderingStub)
        XCTAssertEqual(config.appRenderingConfiguration?.sendingThrottleInterval,
                       AppRenderingConfiguration.defaultSendingThrottleInterval)
        XCTAssert(config.screenRenderingReceiver === renderingStub)
        XCTAssertTrue(config.renderingEnabled)

        config = [.screenLevelRenderingImmediate(renderingStub)]
        XCTAssertTrue(config.renderingEnabled)
        XCTAssert(config.screenRenderingReceiver === renderingStub)
        XCTAssertEqual(config.screenRenderingConfiguration?.reportingPeriod, 0)
    }

    func testAppRenderingConfigurationOption() {
        let appRenderingStub = AppRenderingMetricsReceiverStub()
        let throttle: TimeInterval = 42
        let config: Config = [
            .appLevelRenderingConfig(AppRenderingConfiguration(receiver: appRenderingStub, sendingThrottleInterval: throttle)),
        ]
        XCTAssert(config.renderingEnabled)
        XCTAssert(config.appRenderingReceiver === appRenderingStub)
        XCTAssertEqual(config.appRenderingConfiguration?.sendingThrottleInterval, throttle)
    }

    func testScreenRenderingConfigurationOption() {
        let renderingStub = RenderingMetricsReceiverStub()
        let throttle: TimeInterval = 0.2
        let config: Config = [
            .screenLevelRenderingConfig(ScreenRenderingConfiguration(receiver: renderingStub, reportingPeriod: throttle)),
        ]
        XCTAssert(config.renderingEnabled)
        XCTAssert(config.screenRenderingReceiver === renderingStub)
        XCTAssertEqual(config.screenRenderingConfiguration?.reportingPeriod, throttle)
    }
}
