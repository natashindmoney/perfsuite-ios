//
//  RenderingObserver.swift
//  PerformanceSuite
//
//  Created by Gleb Tarasov on 06/07/2021.
//

import UIKit

final class RenderingObserver<R: RenderingMetricsReceiver>: ViewControllerInstanceObserver, FramesMeterReceiver {

    init(
        screen: R.ScreenIdentifier,
        metricsReceiver: R,
        framesMeter: FramesMeter,
        reportImmediately: Bool = false
    ) {
        self.screen = screen
        self.metricsReceiver = metricsReceiver
        self.framesMeter = framesMeter
        self.reportImmediately = reportImmediately
    }

    private var screen: R.ScreenIdentifier
    private let metricsReceiver: R
    private let framesMeter: FramesMeter
    private let reportImmediately: Bool


    private var metrics = RenderingMetrics.zero

    func beforeInit() {}

    func beforeViewDidLoad() {}

    func afterViewDidAppear() {
        PerformanceMonitoring.queue.async {
            self.metrics = RenderingMetrics.zero
            self.framesMeter.subscribe(receiver: self)
        }
    }

    func afterViewWillAppear() {}

    func beforeViewWillDisappear() {
        PerformanceMonitoring.queue.async {
            self.framesMeter.unsubscribe(receiver: self)
            self.reportMetricsIfNeeded()
        }
    }

    static var identifier: AnyObject {
        return renderingObserverIdentifier
    }

    private func reportMetricsIfNeeded() {
        dispatchPrecondition(condition: .onQueue(PerformanceMonitoring.queue))

        let metrics = self.metrics
        guard metrics != .zero else {
            return
        }

        self.metrics = .zero

        PerformanceMonitoring.consumerQueue.async {
            self.metricsReceiver.renderingMetricsReceived(metrics: metrics, screen: self.screen)
        }
    }

    func updateScreen(_ screen: R.ScreenIdentifier) {
        dispatchPrecondition(condition: .onQueue(PerformanceMonitoring.queue))
        if reportImmediately {
            reportMetricsIfNeeded()
        } else {
            self.metrics = .zero
        }
        self.screen = screen
    }

    func matches(receiver: R) -> Bool {
        return metricsReceiver === receiver
    }

    // MARK: - FramesMeterReceiver

    func frameTicked(frameDuration: CFTimeInterval, refreshRateDuration: CFTimeInterval) {
        dispatchPrecondition(condition: .onQueue(PerformanceMonitoring.queue))
        let currentMetrics = RenderingMetrics.metrics(frameDuration: frameDuration, refreshRateDuration: refreshRateDuration)
        self.metrics = self.metrics + currentMetrics
        if reportImmediately {
            reportMetricsIfNeeded()
        }
    }
}

private let renderingObserverIdentifier: AnyObject = NSObject()
