import Foundation

/// 抽象“延时后执行、可取消”的能力。
/// 生产用主队列延时实现；测试可注入不排入真实队列的实现，
/// 避免练习页的自动进入计时器在单元测试里悬挂（PDM §10.13 可测试性 / 验收 D4）。
protocol DelayedActionScheduling {
    @discardableResult
    func schedule(after seconds: TimeInterval, _ action: @escaping () -> Void) -> DispatchWorkItem
}

struct MainQueueDelayScheduler: DelayedActionScheduling {
    @discardableResult
    func schedule(after seconds: TimeInterval, _ action: @escaping () -> Void) -> DispatchWorkItem {
        let item = DispatchWorkItem(block: action)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
        return item
    }
}
