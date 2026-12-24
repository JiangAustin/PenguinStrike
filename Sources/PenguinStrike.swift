import Cocoa
import Carbon.HIToolbox
import SpriteKit
import os

extension AppDelegate {
    var penguinCommands: [(String, Selector)] {
        [((["老板来了！"] + bossKeyLabels).joined(separator: "  "), #selector(boss)),
         ("📣 集体罢工", #selector(march)), ("🐟 鼠标钓企鹅", #selector(fish)),
         ("冰面打滑", #selector(slip)), ("集体午睡", #selector(nap)),
         ("举牌下班", #selector(leave))]
    }

    func registerBossKey() {
        var events = [kEventHotKeyPressed, kEventHotKeyReleased].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
        }
        let result = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var key = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                    EventParamType(typeEventHotKeyID), nil,
                                    MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr,
                  key.signature == 0x50474E53 else { return OSStatus(eventNotHandledErr) }
            let id = key.id
            let down = GetEventKind(event) == kEventHotKeyPressed
            DispatchQueue.main.async {
                guard let app = NSApp.delegate as? AppDelegate else { return }
                if down {
                    if app.pressedBossKeys.insert(id).inserted { app.boss() }
                } else {
                    app.pressedBossKeys.remove(id)
                }
            }
            return noErr
        }, 2, &events, nil, nil)
        guard result == noErr else { return }
        let shortcuts = [(optionKey, "⌃⌥B"), (shiftKey, "⌃⇧B")]
        for (id, shortcut) in shortcuts.enumerated() {
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(kVK_ANSI_B), UInt32(controlKey | shortcut.0),
                                             EventHotKeyID(signature: 0x50474E53, id: UInt32(id + 1)),
                                             GetApplicationEventTarget(), 0, &ref)
            if status == noErr { bossKeyLabels.append(shortcut.1) }
        }
    }

    @objc func boss() {
        closeSettings()
        guard !stopRequested, !scene.hasFullscreenApp, scene.buddies.contains(where: { $0.kind == .penguin }) else { return }
        scene.hidePenguins()
        statusItem.button?.title = "🙈"
        os_log("PenguinStrike: boss command received")
    }
    @objc func march() { closeSettings(); scene.startGame(.march) }
    @objc func fish() { closeSettings(); scene.startGame(.fish) }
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
        endGame()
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
        endGame()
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
        endGame()
        nextNap = t + rnd(80, 135)
        nextSlip = max(t + 10, nextSlip)
        for b in standing {
            b.slipUntil = 0
            b.napUntil = t + (b.persona == 1 ? 12 : 8)
            b.action = .idle
            b.timer = 1
            say(["休会！", "Zzz…", "梦里有鱼"][b.persona], b, Double(b.napUntil - t))
        }
    }

    func announce(_ text: String) {
        if let b = standing.first ?? penguins.first { say(text, b, 5) }
    }

    func say(_ message: String, _ b: SnowBuddy, _ duration: Double) {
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
            (NSApp.delegate as? AppDelegate)?.statusItem.button?.title = "🐧"
            for (i, b) in penguins.enumerated() {
                b.ladderNode?.isHidden = false
                b.root.run(.sequence([.wait(forDuration: i == 0 ? 0 : 1),
                                      .group([.fadeIn(withDuration: 0.15), .scaleY(to: 1.12, duration: 0.25)]),
                                      .scaleY(to: 1, duration: 0.15)]), withKey: "hide")
                if i == 0 { say("走了吗？", b, 2) }
            }
        }
        if let game {
            let elapsed = t - gameStart
            if elapsed >= (game == .march ? 16 : 20) || penguins.isEmpty {
                endGame()
            } else {
                if game == .fish {
                    let m = NSEvent.mouseLocation
                    bait.position = CGPoint(x: min(size.width - 18, max(18, m.x + 15)),
                                            y: min(size.height - 28, max(18, m.y - 16)))
                }
                return
            }
        }
        if t >= nextMarch {
            startGame(.march)
            if game != nil { return }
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

extension SnowScene {
    func startGame(_ mode: PenguinGame) {
        guard hideUntil == 0, !hasFullscreenApp, !isPaused else { return }
        let previous = game
        endGame()
        nextMarch = t + 240
        guard previous != mode, !penguins.isEmpty else { return }
        game = mode
        gameStart = t
        if mode == .fish {
            bait.fontSize = 28
            bait.verticalAlignmentMode = .center
            bait.zPosition = 50
            world.addChild(bait)
        }
        for b in penguins {
            b.napUntil = 0
            b.slipUntil = 0
            b.wallSide = 0
            b.windowPile = nil
            b.ladderProgress = -1
            b.ladderNode?.removeFromParent()
            b.ladderNode = nil
            removeParachute(b, floatAway: false)
            b.falling = false
            b.vx = 0
            b.vy = 0
            b.body.setScale(1)
            b.action = .stroll
            b.timer = 2
            if mode == .march {
                say(["拒绝加班！", "我要双休", "加鱼不加班"][b.persona], b, 16)
            } else {
                say(["排好队！", "我不饿…", "鱼！我的！"][b.persona], b, 2)
            }
        }
    }

    func flipSign(_ b: SnowBuddy) {
        say(["别为难打工鹅", "我在带薪发呆", "两条鱼也行"][b.persona], b, 16)
        b.jellyWobbleT = 0.5
        spawnBurstParticles(at: b.root.position, hearts: true)
    }

    func endGame() {
        guard game != nil else { return }
        game = nil
        bait.removeFromParent()
        nextSlip = max(nextSlip, t + 8)
        nextNap = max(nextNap, t + 12)
        for b in penguins {
            b.root.childNode(withName: "speech")?.removeFromParent()
            b.body.zRotation = 0
            b.body.position.y = 0
            b.prefersDock = dockPile != nil
            b.falling = b.y > (dockPile?.topY ?? 0) + 2
            b.vy = 0
            b.vx = 0
        }
    }

    func play(_ mode: PenguinGame, _ b: SnowBuddy, _ dt: CGFloat) {
        let age = t - gameStart
        let i = b.persona
        let floor = dockPile?.topY ?? 0
        let target: CGFloat
        let speed: CGFloat
        if mode == .march {
            target = size.width / 2 + sin(age * 0.56) * min(190, size.width * 0.14) + CGFloat(1-i) * 139
            speed = 440
        } else {
            let center = min(size.width - 65, max(65, bait.position.x))
            target = center + [52, -52, 0][i]
            speed = [410, 285, 545][i]
        }
        let dx = target - b.x
        if abs(dx) > 2 { b.dir = dx > 0 ? 1 : -1 }
        let desired = max(-speed, min(speed, dx * 8))
        b.vx += (desired - b.vx) * min(1, dt * (mode == .march ? 12 : 6))
        b.x = min(size.width - 18, max(18, b.x + b.vx * dt))
        let reach = mode == .fish && abs(dx) < 45 && bait.position.y > floor + 120
        let level = floor + (reach ? [44, 0, 88][i] : 0)
        b.y += (level - b.y) * min(1, dt * 9)
        b.root.position = CGPoint(x: b.x, y: b.y)
        b.root.xScale = b.dir
        b.body.position.y = abs(sin(age * 10 + CGFloat(i))) * (reach ? 13 : 5)
        b.body.zRotation = sin(age * 10 + CGFloat(i)) * 0.12 - abs(b.vx) / 2000
    }
}
