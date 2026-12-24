import Cocoa
import Carbon.HIToolbox
import SpriteKit

extension AppDelegate {
    var penguinCommands: [(String, Selector)] {
        [(bossKey == nil ? "老板来了！" : "老板来了！    ⌃⌥B", #selector(boss)),
         ("冰面打滑", #selector(slip)), ("集体午睡", #selector(nap)),
         ("举牌下班", #selector(leave))]
    }

    func registerBossKey() {
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let result = InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { (NSApp.delegate as? AppDelegate)?.boss() }
            return noErr
        }, 1, &event, nil, nil)
        guard result == noErr else { return }
        RegisterEventHotKey(UInt32(kVK_ANSI_B), UInt32(controlKey | optionKey),
                            EventHotKeyID(signature: 0x50474E53, id: 1),
                            GetApplicationEventTarget(), 0, &bossKey)
    }

    @objc func boss() { closeSettings(); scene.hidePenguins() }
    @objc func slip() { closeSettings(); scene.slide() }
    @objc func nap() { closeSettings(); scene.sleepTogether() }
    @objc func leave() { closeSettings(); scene.announce("到点了，撤！") }
}

extension SnowScene {
    private var penguins: [SnowBuddy] {
        buddies.filter { $0.kind == .penguin && $0 !== draggedBuddy }
    }

    private var standing: [SnowBuddy] {
        penguins.filter { !$0.falling && $0.wallSide == 0 && $0.ladderProgress < 0 && $0.cannonActiveUntil <= t }
    }

    func hidePenguins() {
        guard hideUntil == 0 else { hideUntil = max(t, 0.001); return }
        hideUntil = t + 6
        nextSlip = max(nextSlip, hideUntil + 5)
        nextNap = max(nextNap, hideUntil + 5)
        for b in penguins {
            b.napUntil = 0
            b.slipUntil = 0
            b.root.childNode(withName: "speech")?.removeFromParent()
            b.ladderNode?.isHidden = true
            b.root.removeAction(forKey: "hide")
            spawnBurstParticles(at: b.root.position, hearts: false)
        }
    }

    func slide() {
        guard hideUntil == 0 else { return }
        nextSlip = t + rnd(25, 48)
        for (index, bird) in standing.sorted(by: { $0.x < $1.x }).enumerated() {
            bird.root.childNode(withName: "speech")?.removeFromParent()
            bird.napUntil = 0
            bird.slipUntil = t + 1.25 + CGFloat(index) * 0.18
            bird.action = .stroll
            bird.timer = 2
            spawnBurstParticles(at: bird.root.position, hearts: false)
            if index == 0 { say("谁打的蜡？", bird, 1.8) }
        }
    }

    func sleepTogether() {
        guard hideUntil == 0 else { return }
        nextNap = t + rnd(80, 135)
        nextSlip = max(t + 10, nextSlip)
        for b in standing {
            b.slipUntil = 0
            b.napUntil = t + 8
            b.action = .idle
            b.timer = 1
            say("Zzz", b, 8)
        }
    }

    func announce(_ text: String) {
        if let b = standing.first ?? penguins.first { say(text, b, 5) }
    }

    private func say(_ message: String, _ b: SnowBuddy, _ duration: Double) {
        b.root.childNode(withName: "speech")?.removeFromParent()
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = message
        label.fontSize = 13
        label.fontColor = NSColor(calibratedRed: 0.09, green: 0.16, blue: 0.25, alpha: 1)
        label.verticalAlignmentMode = .center
        let width = label.frame.width + 22
        let bubble = SKShapeNode(rectOf: CGSize(width: width, height: 27), cornerRadius: 13)
        bubble.name = "speech"
        bubble.fillColor = NSColor(calibratedRed: 1, green: 0.95, blue: 0.76, alpha: 1)
        bubble.strokeColor = .white
        bubble.zPosition = 30
        label.zPosition = 1
        bubble.addChild(label)
        b.root.addChild(bubble)
        bubble.run(.sequence([.wait(forDuration: duration), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    func stepStrike() {
        if hideUntil > 0 {
            if t < hideUntil {
                let visible = max(0, 1 - (t - (hideUntil - 6)) / 0.24)
                for b in penguins {
                    b.root.alpha = visible
                    b.root.yScale = max(0.02, visible)
                }
                return
            }
            hideUntil = 0
            for (i, b) in penguins.enumerated() {
                b.ladderNode?.isHidden = false
                b.root.run(.sequence([.wait(forDuration: i == 0 ? 0 : 1),
                                      .group([.fadeIn(withDuration: 0.15), .scaleY(to: 1.12, duration: 0.25)]),
                                      .scaleY(to: 1, duration: 0.15)]), withKey: "hide")
                if i == 0 { say("走了吗？", b, 2) }
            }
        }
        if t >= nextNap { sleepTogether() }
        if t >= nextSlip { slide() }
        if t >= nextClockCheck {
            nextClockCheck = t + 10
            let clock = Calendar.current.dateComponents([.hour, .minute], from: Date())
            if lastReminderHour == nil { announce("今天也不想上班！") }
            if clock.minute == 0, clock.hour != lastReminderHour,
               let hour = clock.hour, let text = [9:"先喝杯咖啡",12:"开饭！",14:"午睡时间",18:"该下班了！",22:"别太晚哦",0:"还不睡？"][hour] {
                if hour == 14 { sleepTogether() }
                announce(text)
            }
            lastReminderHour = clock.hour
        }
    }
}
