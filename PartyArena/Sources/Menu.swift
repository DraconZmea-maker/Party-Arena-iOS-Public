import UIKit
import SpriteKit

extension SKColor {
    static let arenaBackground = SKColor(red:0.075,green:0.09,blue:0.19,alpha:1)
    static let players: [SKColor] = [.systemRed,.systemBlue,.systemGreen,.systemYellow]
}

class ArenaScene: SKScene {
    weak var controller: GameController?
    var buttons: [String: () -> Void] = [:]
    init(size: CGSize, controller: GameController) { self.controller = controller; super.init(size:size); anchorPoint = CGPoint(x:0.5,y:0.5) }
    required init?(coder: NSCoder) { fatalError() }
    func label(_ text: String, at point: CGPoint, size: CGFloat = 20, color: SKColor = .white, name: String? = nil) -> SKLabelNode {
        let node = SKLabelNode(fontNamed:"AvenirNext-Bold")
        node.text = text; node.fontSize = size; node.fontColor = color; node.verticalAlignmentMode = .center; node.position = point; node.name = name; addChild(node); return node
    }
    func button(_ text: String, at point: CGPoint, width: CGFloat = 140, color: SKColor = .systemIndigo, action: @escaping () -> Void) {
        let key = UUID().uuidString
        let node = SKShapeNode(rectOf: CGSize(width:width,height:42),cornerRadius:14)
        node.fillColor = color; node.strokeColor = .white.withAlphaComponent(0.2); node.lineWidth = 2; node.position = point; node.name = key
        addChild(node)
        let caption = SKLabelNode(fontNamed:"AvenirNext-DemiBold")
        caption.text = text; caption.fontSize = 15; caption.verticalAlignmentMode = .center; caption.name = key
        node.addChild(caption); buttons[key] = action
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { var node = atPoint(touch.location(in:self)); if node.name == nil { node = node.parent ?? node }; if let name = node.name, let action = buttons[name] { action() } }
    }
    func background() {
        backgroundColor = Store.shared.theme == 1 ? .black : Store.shared.theme == 2 ? .systemTeal : .arenaBackground
        for i in 0..<14 {
            let star = SKShapeNode(circleOfRadius: CGFloat((i%3)+1))
            star.fillColor = .white.withAlphaComponent(0.25); star.strokeColor = .clear
            star.position = CGPoint(x:CGFloat((i*97)%790)-395,y:CGFloat((i*59)%310)-155)
            addChild(star)
            star.run(.repeatForever(.sequence([.fadeAlpha(to:0.1,duration:1.2),.fadeAlpha(to:0.8,duration:1.2)])))
        }
    }
}

final class MenuScene: ArenaScene {
    override func didMove(to view: SKView) {
        background()
        label("✦ PARTY ARENA ✦",at:CGPoint(x:0,y:140),size:38,color:.systemYellow)
        label("ВЕРСИЯ 1.0  •  ИГРАЙТЕ ВМЕСТЕ",at:CGPoint(x:0,y:110),size:11,color:.lightGray)
        for n in 1...4 {
            button("\(n) \(n == 1 ? "ИГРОК" : "ИГРОКА")",at:CGPoint(x:CGFloat(n-1)*163-244,y:44),color:SKColor.players[n-1]) { [weak self] in self?.controller?.show(LibraryScene(size:self!.size,controller:self!.controller!,players:n)) }
        }
        button("ТУРНИР",at:CGPoint(x:-160,y:-21),color:.systemPurple) { [weak self] in self?.controller?.show(TournamentScene(size:self!.size,controller:self!.controller!)) }
        button("СЛУЧАЙНАЯ ИГРА",at:CGPoint(x:0,y:-21),width:164,color:.systemOrange) { [weak self] in self?.controller?.show(LibraryScene(size:self!.size,controller:self!.controller!,players:2,random:true)) }
        button("30 МИНИ-ИГР",at:CGPoint(x:160,y:-21),color:.systemPink) { [weak self] in self?.controller?.show(LibraryScene(size:self!.size,controller:self!.controller!,players:2)) }
        button("⚙",at:CGPoint(x:353,y:153),width:48,color:.darkGray) { [weak self] in self?.controller?.show(SettingsScene(size:self!.size,controller:self!.controller!)) }
        button("◷",at:CGPoint(x:297,y:153),width:48,color:.darkGray) { [weak self] in self?.controller?.show(StatisticsScene(size:self!.size,controller:self!.controller!)) }
        label("Один телефон • До четырёх игроков • Без интернета",at:CGPoint(x:0,y:-118),size:15,color:.systemTeal)
    }
}

final class LibraryScene: ArenaScene {
    let playersCount: Int
    var page = 0
    var bots = 0
    let random: Bool
    init(size: CGSize, controller: GameController, players: Int, random: Bool = false) { playersCount = players; self.random = random; bots = players == 1 ? 1 : 0; super.init(size:size,controller:controller) }
    required init?(coder:NSCoder) { fatalError() }
    override func didMove(to view:SKView) { if random { start(Int.random(in:0..<30)); return }; draw() }
    func draw() {
        removeAllChildren(); buttons.removeAll(); background()
        label("ВЫБЕРИ ИГРУ",at:CGPoint(x:0,y:160),size:26,color:.systemYellow)
        button("←",at:CGPoint(x:-372,y:155),width:45) { [weak self] in self?.controller?.openMenu() }
        button("БОТЫ: \(bots)",at:CGPoint(x:320,y:155),width:120,color:.systemTeal) { [weak self] in guard let self = self else{return}; self.bots = (self.bots+1)%(5-self.playersCount); self.draw() }
        for i in 0..<10 {
            let index = page*10+i
            let game = MiniGame.all[index]
            let x = CGFloat(i%5)*155-310, y = CGFloat(1-i/5)*110-57
            let tile = SKShapeNode(rectOf:CGSize(width:145,height:92),cornerRadius:16)
            tile.position = CGPoint(x:x,y:y); tile.fillColor = SKColor.players[index%4].withAlphaComponent(0.55); tile.strokeColor = .white.withAlphaComponent(0.35); addChild(tile)
            let icon = label(game.symbol,at:CGPoint(x:x,y:y+19),size:28)
            icon.name = "game\(index)"
            let title = label(game.title,at:CGPoint(x:x,y:y-20),size:12)
            title.name = "game\(index)"; tile.name = "game\(index)"
            buttons["game\(index)"] = { [weak self] in self?.start(index) }
        }
        label("\(page+1) / 3",at:CGPoint(x:0,y:-160),size:15)
        button("◀",at:CGPoint(x:-80,y:-160),width:55) { [weak self] in guard let self = self else{return}; self.page = (self.page+2)%3; self.draw() }
        button("▶",at:CGPoint(x:80,y:-160),width:55) { [weak self] in guard let self = self else{return}; self.page = (self.page+1)%3; self.draw() }
    }
    func start(_ index:Int) { controller?.show(PlayScene(size:size,controller:controller!,game:index,humans:playersCount,bots:bots)) }
}

final class SettingsScene: ArenaScene {
    override func didMove(to view:SKView) { draw() }
    func draw() {
        removeAllChildren(); buttons.removeAll(); background()
        label("НАСТРОЙКИ",at:CGPoint(x:0,y:155),size:30,color:.systemYellow)
        button("←",at:CGPoint(x:-370,y:155),width:48) { [weak self] in self?.controller?.openMenu() }
        let store = Store.shared
        let rows:[(String,()->Void)] = [
            ("ТЕМА: \(["СВЕТЛАЯ","ТЁМНАЯ","ЦВЕТНАЯ"][store.theme%3])",{store.theme = (store.theme+1)%3}),
            ("БОТЫ: \(["ЛЁГКИЕ","СРЕДНИЕ","СЛОЖНЫЕ"][store.difficulty%3])",{store.difficulty = (store.difficulty+1)%3}),
            ("МУЗЫКА: \(Int(store.music*100))%",{store.music = Float((Int(store.music*10)+1)%11)/10}),
            ("ЭФФЕКТЫ: \(Int(store.effects*100))%",{store.effects = Float((Int(store.effects*10)+1)%11)/10}),
            ("ВИБРАЦИЯ: \(store.haptics ? "ДА":"НЕТ")",{store.haptics.toggle()}),
            ("УПРАВЛЕНИЕ: \(["ОБЫЧНОЕ","КРУПНОЕ","ОГРОМНОЕ"][store.controlSize%3])",{store.controlSize = (store.controlSize+1)%3})
        ]
        for (i,row) in rows.enumerated() {
            button(row.0,at:CGPoint(x:i%2 == 0 ? -150:150,y:CGFloat(1-i/2)*84-46),width:265) { [weak self] in row.1(); self?.draw() }
        }
    }
}

final class StatisticsScene: ArenaScene {
    override func didMove(to view:SKView) {
        background(); let store = Store.shared
        label("СТАТИСТИКА",at:CGPoint(x:0,y:158),size:29,color:.systemYellow)
        button("←",at:CGPoint(x:-370,y:155),width:48) { [weak self] in self?.controller?.openMenu() }
        label("Время: \(Int(store.totalTime)) с   •   Матчи: \(store.matches)   •   Турниры: \(store.tournaments)",at:CGPoint(x:0,y:111),size:18)
        for i in 0..<4 { label("\(["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ"][i]): \(store.wins(i)) побед",at:CGPoint(x:-230+CGFloat(i%2)*460,y:65-CGFloat(i/2)*30),size:16,color:SKColor.players[i]) }
        let ranked = (0..<30).sorted { store.gameTime($0)>store.gameTime($1) }
        label("ЧАЩЕ ВСЕГО: \(MiniGame.all[ranked[0]].title)",at:CGPoint(x:0,y:-6),size:17)
        let total = ranked.reduce(0.0){$0+store.gameTime($1)}
        var angle:CGFloat = -.pi/2
        for i in ranked where store.gameTime(i)>0 {
            let amount = CGFloat(store.gameTime(i)/max(total,1)) * 2 * .pi
            let path = UIBezierPath(); path.move(to:.zero); path.addArc(withCenter:.zero,radius:67,startAngle:angle,endAngle:angle+amount,clockwise:false); path.close()
            let slice = SKShapeNode(path:path.cgPath); slice.position = CGPoint(x:0,y:-100); slice.fillColor = SKColor.players[i%4]; slice.strokeColor = .arenaBackground; slice.name = "slice\(i)"; addChild(slice)
            buttons["slice\(i)"] = { [weak self] in self?.childNode(withName:"detail")?.removeFromParent(); self?.label("\(MiniGame.all[i].title): \(Int(store.gameTime(i))) с",at:CGPoint(x:235,y:-95),size:14,name:"detail") }
            angle += amount
        }
        if total == 0 { label("Сыграй матч, чтобы увидеть диаграмму",at:CGPoint(x:0,y:-100),size:16) }
    }
}

final class TournamentScene: ArenaScene {
    override func didMove(to view:SKView) {
        background(); label("ТУРНИР",at:CGPoint(x:0,y:145),size:32,color:.systemYellow)
        button("←",at:CGPoint(x:-360,y:145),width:50) { [weak self] in self?.controller?.openMenu() }
        for (i,n) in [5,10,15,30].enumerated() {
            button("\(n) ИГР",at:CGPoint(x:CGFloat(i)*158-237,y:55),color:SKColor.players[i]) { [weak self] in guard let self = self else{return}; self.controller?.show(TournamentSetupScene(size:self.size,controller:self.controller!,count:n)) }
        }
        label("Победа: 3 • Второе место: 2 • Третье: 1",at:CGPoint(x:0,y:-65),size:17)
    }
}

final class TournamentSetupScene: ArenaScene {
    let count:Int
    var humans = 2, manual = false
    init(size:CGSize,controller:GameController,count:Int){self.count = count;super.init(size:size,controller:controller)}
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){draw()}
    func draw(){removeAllChildren();buttons.removeAll();background();label("ТУРНИР: \(count) ИГР",at:CGPoint(x:0,y:135),size:28)
        button("ИГРОКОВ: \(humans)",at:CGPoint(x:-140,y:35),width:180){[weak self] in self?.humans = (self!.humans%4)+1;self?.draw()}
        button("\(manual ? "ПО ПОРЯДКУ":"СЛУЧАЙНО")",at:CGPoint(x:140,y:35),width:180){[weak self] in self?.manual.toggle();self?.draw()}
        button("НАЧАТЬ",at:CGPoint(x:0,y:-75),width:220,color:.systemGreen){[weak self] in guard let self = self else{return};let games = self.manual ? Array(0..<self.count):Array((0..<self.count).map{_ in Int.random(in:0..<30)});let tournament = Tournament(games:games,humans:self.humans);self.controller?.show(PlayScene(size:self.size,controller:self.controller!,game:games[0],humans:self.humans,bots:4-self.humans,tournament:tournament))}
    }
}

final class Tournament {
    var games:[Int]
    let humans:Int
    var round = 0, scores = [Int](repeating:0,count:4)
    init(games:[Int],humans:Int){self.games = games;self.humans = humans}
    func award(_ order:[Int]) {
        for (rank,id) in order.enumerated() where id<4 { scores[id] += max(0,3-rank) }
        round += 1
        if round == games.count && scores.filter({ $0 == scores.max() }).count > 1 {
            games.append(Int.random(in:0..<MiniGame.all.count))
        }
    }
}
