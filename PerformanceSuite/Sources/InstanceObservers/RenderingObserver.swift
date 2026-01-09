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
        reportingPeriod: TimeInterval? = nil
    ) {
        if let reportingPeriod = reportingPeriod {
            precondition(reportingPeriod >= 0, "Reporting period should be non-negative")
        }
        self.screen = screen
        self.metricsReceiver = metricsReceiver
        self.framesMeter = framesMeter
        self.reportingPeriod = reportingPeriod
    }

    private var screen: R.ScreenIdentifier
    private let metricsReceiver: R
    private let framesMeter: FramesMeter
    private let reportingPeriod: TimeInterval?
    private var scheduledReport: DispatchWorkItem?
    private var isReportingTimerActive = false


    private var metrics = RenderingMetrics.zero

    func beforeInit() {}

    func beforeViewDidLoad() {}

    func afterViewDidAppear() {
        PerformanceMonitoring.queue.async {
            self.metrics = RenderingMetrics.zero
            self.framesMeter.subscribe(receiver: self)
            self.startReportingIfNeeded()
        }
    }

    func afterViewWillAppear() {}

    func beforeViewWillDisappear() {
        PerformanceMonitoring.queue.async {
            self.cancelScheduledReport()
            self.framesMeter.unsubscribe(receiver: self)
            self.reportMetrics()
        }
    }

    static var identifier: AnyObject {
        return renderingObserverIdentifier
    }

    private func reportMetrics(force: Bool = false) {
        dispatchPrecondition(condition: .onQueue(PerformanceMonitoring.queue))

        let metrics = self.metrics
        guard force || metrics != .zero else {
            return
        }

        self.metrics = .zero

        PerformanceMonitoring.consumerQueue.async {
            self.metricsReceiver.renderingMetricsReceived(metrics: metrics, screen: self.screen)
        }
    }

    func updateScreen(_ screen: R.ScreenIdentifier) {
        dispatchPrecondition(condition: .onQueue(PerformanceMonitoring.queue))
        if reportingPeriod != nil {
            cancelScheduledReport()
            reportMetrics()
        } else {
            self.metrics = .zero
        }
        self.screen = screen
        if reportingPeriod != nil {
            isReportingTimerActive = false
            startReportingIfNeeded()
        }
    }

    func matches(receiver: R) -> Bool {
        return metricsReceiver === receiver
    }

    // MARK: - FramesMeterReceiver

    func frameTicked(frameDuration: CFTimeInterval, refreshRateDuration: CFTimeInterval) {
        dispatchPrecondition(condition: .onQueue(PerformanceMonitoring.queue))
        let currentMetrics = RenderingMetrics.metrics(frameDuration: frameDuration, refreshRateDuration: refreshRateDuration)
        self.metrics = self.metrics + currentMetrics
        if reportingPeriod == 0 {
            reportMetrics()
        }
    }

    private func startReportingIfNeeded() {
        guard let reportingPeriod = reportingPeriod, reportingPeriod > 0 else {
            return
        }
        isReportingTimerActive = true
        scheduleNextReportingEvent(after: reportingPeriod)
    }

    private func scheduleNextReportingEvent(after period: TimeInterval) {
        guard isReportingTimerActive else {
            return
        }
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            guard self.isReportingTimerActive else { return }
            self.reportMetrics(force: true)
            self.scheduleNextReportingEvent(after: period)
        }
        scheduledReport = workItem
        PerformanceMonitoring.queue.asyncAfter(deadline: .now() + period, execute: workItem)
    }

    private func cancelScheduledReport() {
        isReportingTimerActive = false
        scheduledReport?.cancel()
        scheduledReport = nil
    }
}

private let renderingObserverIdentifier: AnyObject = NSObject()
