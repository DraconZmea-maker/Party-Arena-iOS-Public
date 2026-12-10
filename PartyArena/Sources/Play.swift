import UIKit
import SpriteKit

private struct Fighter {
    var node: SKNode
    var velocity = CGVector.zero
    var input = CGVector.zero
    var health = 3
    var score = 0
    var alive = true
    var cooldown = 0.0
    var trail: [CGPoint] = []
    var human: Bool
    var target = CGPoint.zero
}

final class PlayScene: ArenaScene {
    let game:Int, humans:Int, bots:Int
    let tournament:Tournament?
    private var fighters:[Fighter] = []
    private var inputTouches:[ObjectIdentifier:(Int,CGPoint)] = [:]
    private var objects:[SKNode] = []
    private var ball:SKShapeNode?
    private var ballVelocity = CGVector(dx:125,dy:80)
    private var clock = 0.0, elapsed = 0.0, previous = 0.0, spawn = 0.0, hazard = 0.0
    private var started = false, finished = false, pausedGame = false
    private var holder = 0, signal = 0.0, memoryIndex = 0
    private var memoryPattern:[Int] = []
    private var memoryProgress = [Int](repeating:0,count:4)
    private var countdown:SKLabelNode?
    private var hud:SKLabelNode?
    private var overlay:[SKNode] = []
    private var tiles:[Int:Int] = [:]
    private var phase = 0
    private let field = CGRect(x:-270,y:-125,width:540,height:250)
    private var participants:Int { min(4,humans+bots) }
    init(size:CGSize,controller:GameController,game:Int,humans:Int,bots:Int,tournament:Tournament? = nil) {
        self.game = game;self.humans = humans;self.bots = bots;self.tournament = tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView) {
        background(); drawArena(); setupPlayers(); setupGame()
        label(MiniGame.all[game].title.uppercased(),at:CGPoint(x:0,y:166),size:23,color:.systemYellow)
        hud = label("",at:CGPoint(x:0,y:140),size:15)
        label("Джойстик — двигаться • касание второй рукой — действие",at:CGPoint(x:0,y:-175),size:11,color:.lightGray)
        let pause = label("Ⅱ",at:CGPoint(x:374,y:161),size:27,name:"pause");pause.zPosition = 20
        countdown = label(MiniGame.all[game].rule,at:CGPoint(x:0,y:9),size:20,color:.white)
        countdown?.zPosition = 20
        let backdrop = SKShapeNode(rectOf:CGSize(width:590,height:72),cornerRadius:15)
        backdrop.fillColor = .black.withAlphaComponent(0.85);backdrop.strokeColor = .systemYellow;backdrop.position = CGPoint(x:0,y:9);backdrop.zPosition = 19;backdrop.name = "intro";addChild(backdrop)
        run(.sequence([.wait(forDuration:2),.run { [weak self] in self?.countdown?.text = "3" },.wait(forDuration:0.65),.run { [weak self] in self?.countdown?.text = "2" },.wait(forDuration:0.65),.run { [weak self] in self?.countdown?.text = "1" },.wait(forDuration:0.65),.run { [weak self] in self?.countdown?.removeFromParent();self?.childNode(withName:"intro")?.removeFromParent();self?.started = true }]))
    }
    private func drawArena(){
        let board = SKShapeNode(rectOf:field.size,cornerRadius:22)
        board.fillColor = SKColor(red:0.12,green:0.18,blue:0.29,alpha:1);board.strokeColor = .systemTeal;board.lineWidth = 3;board.zPosition = -2;addChild(board)
        let mode = game
        if [3,6,16,29].contains(mode) {
            let circle = SKShapeNode(circleOfRadius:113);circle.strokeColor = .white.withAlphaComponent(0.55);circle.lineWidth = 5;circle.fillColor = .clear;addChild(circle)
        }
        if [1,9,17,20].contains(mode) {
            for x in [-258,258] { let goal = SKShapeNode(rectOf:CGSize(width:8,height:80));goal.fillColor = .white;goal.strokeColor = .clear;goal.position = CGPoint(x:x,y:0);addChild(goal) }
        }
        if [2,19,28].contains(mode) {
            for x in [-240,-120,0,120,240] { let line = SKShapeNode(rectOf:CGSize(width:4,height:245));line.fillColor = .white.withAlphaComponent(0.2);line.strokeColor = .clear;line.position = CGPoint(x:x,y:0);addChild(line) }
        }
        if mode == 22 || mode == 16 {
            for x in 0..<12 {for y in 0..<5 {
                let tile = SKShapeNode(rectOf:CGSize(width:43,height:43),cornerRadius:3)
                tile.position = CGPoint(x:CGFloat(x)*46-253,y:CGFloat(y)*46-92);tile.fillColor = .white.withAlphaComponent(0.09);tile.strokeColor = .clear;tile.name = "tile\(x*5+y)";tile.zPosition = -1;addChild(tile)
            }}
        }
        if mode == 12 {
            for x in stride(from:-230,through:230,by:46) { for y in stride(from:-90,through:90,by:46) where (abs(x)+abs(y))%3 == 0 {
                let wall = SKShapeNode(rectOf:CGSize(width:8,height:34),cornerRadius:2);wall.fillColor = .systemIndigo;wall.strokeColor = .clear;wall.position = CGPoint(x:x,y:y);wall.name = "wall";addChild(wall);objects.append(wall)
            }}
            label("🏁",at:CGPoint(x:245,y:100),size:28)
        }
        if [0,4,21].contains(mode) {
            for p in [CGPoint(x:-100,y:48),CGPoint(x:90,y:-35)] {
                let cover = SKShapeNode(rectOf:CGSize(width:38,height:34),cornerRadius:7);cover.fillColor = .darkGray;cover.strokeColor = .clear;cover.position = p;cover.name = "wall";addChild(cover);objects.append(cover)
            }
        }
    }
    private func setupPlayers(){
        let positions = [CGPoint(x:-190,y:-65),CGPoint(x:190,y:65),CGPoint(x:-190,y:65),CGPoint(x:190,y:-65)]
        let symbols = ["🟥","🟦","🟩","🟨"]
        for i in 0..<participants {
            let icon = SKLabelNode(fontNamed:"AppleColorEmoji")
            icon.text = game == 0 ? "🚜" : game == 2 ? "🏎" : game == 5 ? "🐍" : game == 10 ? "🚀" : game == 18 ? "🚢" : game == 19 ? "🚤" : game == 28 ? "🐎" : symbols[i]
            icon.fontSize = 26;icon.verticalAlignmentMode = .center;icon.horizontalAlignmentMode = .center
            icon.position = positions[i];icon.zPosition = 4;addChild(icon)
            let ring = SKShapeNode(circleOfRadius:19);ring.strokeColor = SKColor.players[i];ring.lineWidth = 4;ring.fillColor = .clear;ring.zPosition = -0.1;icon.addChild(ring)
            fighters.append(Fighter(node:icon,human:i<humans,target:CGPoint(x:0,y:0)))
            if i<humans {
                let corners = [CGPoint(x:-356,y:-111),CGPoint(x:356,y:106),CGPoint(x:-356,y:106),CGPoint(x:356,y:-111)]
                let stick = SKShapeNode(circleOfRadius:CGFloat(35+Store.shared.controlSize%3*7));stick.fillColor = SKColor.players[i].withAlphaComponent(0.16);stick.strokeColor = SKColor.players[i].withAlphaComponent(0.65);stick.lineWidth = 2;stick.position = corners[i];stick.name = "stick\(i)";stick.zPosition = 10;addChild(stick)
                let dot = SKShapeNode(circleOfRadius:8);dot.fillColor = SKColor.players[i];dot.strokeColor = .clear;stick.addChild(dot)
                let action = SKShapeNode(circleOfRadius:20);action.fillColor = SKColor.players[i].withAlphaComponent(0.7);action.strokeColor = .white;action.position = CGPoint(x:corners[i].x+(i==0 || i==2 ? 73:-73),y:corners[i].y);action.name = "action\(i)";action.zPosition = 10;addChild(action)
                let icon = SKLabelNode(text:"●");icon.fontSize = 15;icon.verticalAlignmentMode = .center;icon.name = "action\(i)";action.addChild(icon)
            }
        }
    }
    private func setupGame(){
        clock = [2,15,19,28].contains(game) ? 75:45
        if [1,9,17,20].contains(game){makeBall(11,game==17 ? .white:.systemOrange)}
        if game==7 {holder = Int.random(in:0..<participants);hazard = 8}
        if game==23 { signal = Double.random(in:1.5...4) }
        if game==24 {memoryPattern = (0..<5).map{_ in Int.random(in:0..<4)};signal = 2}
        if game==15 {for i in 0..<5 {spawnItem(at:CGPoint(x:CGFloat(i)*96-192,y:CGFloat(i%2)*110-55),kind:"▣",value:0)}}
        if game==29 {hazard = 115}
    }
    private func makeBall(_ radius:CGFloat,_ color:SKColor){let node = SKShapeNode(circleOfRadius:radius);node.fillColor = color;node.strokeColor = .white;node.lineWidth = 2;node.position = .zero;node.zPosition = 2;addChild(node);ball = node}
    private func spawnItem(at point:CGPoint? = nil,kind:String,value:Int = 1){
        let node = SKLabelNode(fontNamed:"AppleColorEmoji");node.text = kind;node.fontSize = 24;node.verticalAlignmentMode = .center;node.position = point ?? CGPoint(x:CGFloat.random(in:-240...240),y:CGFloat.random(in:-99...99));node.name = "item\(value)";node.zPosition = 1;addChild(node);objects.append(node)
    }
    private func fire(_ id:Int){
        guard started && !finished && !pausedGame && fighters[id].alive && fighters[id].cooldown<=0 else{return}
        if game==23 { reaction(id);return }
        if game==24 { memoryTap(id);return }
        if game==28 { fighters[id].velocity.dy += 155;return }
        if [1,9,17,20].contains(game){
            if let ball = ball, distance(ball.position,fighters[id].node.position)<55 {let dir = unit(from:fighters[id].node.position,to:ball.position);ballVelocity = CGVector(dx:dir.dx*250,dy:dir.dy*250); fighters[id].cooldown = 0.3 }
            return
        }
        if game==11 {spawnItem(at:fighters[id].node.position,kind:"🎣",value:3);fighters[id].cooldown = 1;return}
        if game==7 {
            if holder==id { if let nearest = (0..<participants).filter({$0 != id && fighters[$0].alive}).min(by:{distance(fighters[$0].node.position,fighters[id].node.position)<distance(fighters[$1].node.position,fighters[id].node.position)}),distance(fighters[nearest].node.position,fighters[id].node.position)<85 {holder = nearest;fighters[id].score+=1} };return
        }
        if [0,4,10,14,18,21,29].contains(game) {
            let vector = fighters[id].input.dx == 0 && fighters[id].input.dy == 0 ? unit(from:fighters[id].node.position,to:fighters[(id+1)%participants].node.position):fighters[id].input
            let projectile = SKShapeNode(circleOfRadius:game==14 ? 4:6);projectile.fillColor = SKColor.players[id];projectile.strokeColor = .white;projectile.position = fighters[id].node.position;projectile.name = "shot\(id)";projectile.userData = NSMutableDictionary(dictionary:["vx":vector.dx*CGFloat(game==14 ? 225:300),"vy":vector.dy*CGFloat(game==14 ? 225:300)]);addChild(projectile);objects.append(projectile);fighters[id].cooldown = game==14 ? 0.65:0.42
        } else {fighters[id].velocity.dx += fighters[id].input.dx*110;fighters[id].velocity.dy += fighters[id].input.dy*110;fighters[id].cooldown = 0.35}
    }
    private func reaction(_ id:Int){if elapsed>=signal && phase==0 {fighters[id].score+=2;phase = 1;signal = elapsed+Double.random(in:1.3...3)} else {fighters[id].score-=1}}
    private func memoryTap(_ id:Int){
        guard elapsed>=signal else{return}
        let move = fighters[id].input
        let selected: Int
        if fighters[id].human {
            selected = abs(move.dx)>abs(move.dy) ? (move.dx<0 ? 0:1) : (move.dy>0 ? 2:3)
        } else { selected = memoryPattern[memoryProgress[id]] }
        if selected == memoryPattern[memoryProgress[id]] {
            memoryProgress[id]+=1
            if memoryProgress[id] == memoryPattern.count {
                fighters[id].score+=memoryPattern.count
                memoryProgress[id] = 0
                memoryPattern.append(Int.random(in:0..<4))
                signal = elapsed+2
            }
        } else {fighters[id].score = max(0,fighters[id].score-1);memoryProgress[id] = 0}
        fighters[id].cooldown = 0.35
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let point = touch.location(in:self),hit = atPoint(point)
            if hit.name=="pause" {pauseMenu();continue}
            if pausedGame || finished {let node = hit.name == nil ? hit.parent:hit;if let key = node?.name,let action = buttons[key]{action()};continue}
            guard started else{continue}
            let node = hit.name == nil ? hit.parent:hit
            if let name = node?.name,name.hasPrefix("action"),let id = Int(name.dropFirst(6)),id<humans {fire(id);continue}
            let corners = [CGPoint(x:-356,y:-111),CGPoint(x:356,y:106),CGPoint(x:-356,y:106),CGPoint(x:356,y:-111)]
            if let id = (0..<humans).min(by:{distance(corners[$0],point)<distance(corners[$1],point)}),distance(corners[id],point)<100 {inputTouches[ObjectIdentifier(touch)] = (id,corners[id]);updateTouch(touch)}
            else if game==23 || game==24 {fire(Int.random(in:0..<humans))}
        }
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){for touch in touches {updateTouch(touch)}}
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?){release(touches)}
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){release(touches)}
    private func updateTouch(_ touch:UITouch){guard let (id,center) = inputTouches[ObjectIdentifier(touch)] else{return};let point = touch.location(in:self);let dx = point.x-center.x,dy = point.y-center.y;let length = max(35,sqrt(dx*dx+dy*dy));fighters[id].input = CGVector(dx:dx/length,dy:dy/length)}
    private func release(_ touches:Set<UITouch>){for touch in touches {if let (id,_) = inputTouches.removeValue(forKey:ObjectIdentifier(touch)){fighters[id].input = .zero}}}
    private func pauseMenu(){guard started && !finished else{return};pausedGame = true;let shade = SKShapeNode(rectOf:CGSize(width:520,height:260),cornerRadius:25);shade.fillColor = .black.withAlphaComponent(0.93);shade.strokeColor = .systemYellow;shade.zPosition = 30;shade.name = "shade";addChild(shade);overlay.append(shade)
        menuButton("ПРОДОЛЖИТЬ",at:CGPoint(x:0,y:60)){[weak self] in self?.closePause()}
        menuButton("ЗАНОВО",at:CGPoint(x:0,y:0)){[weak self] in guard let self = self else{return};self.controller?.show(PlayScene(size:self.size,controller:self.controller!,game:self.game,humans:self.humans,bots:self.bots,tournament:self.tournament))}
        menuButton("ГЛАВНОЕ МЕНЮ",at:CGPoint(x:0,y:-60)){[weak self] in self?.controller?.openMenu()}
    }
    private func menuButton(_ text:String,at point:CGPoint,action:@escaping()->Void){button(text,at:point,width:205,color:.systemIndigo,action:action);children.last?.zPosition = 31; if let last = children.last{overlay.append(last)}}
    private func closePause(){overlay.forEach{$0.removeFromParent()};overlay.removeAll();buttons.removeAll();pausedGame = false;previous = 0}
    override func update(_ currentTime:TimeInterval){
        if previous==0 {previous = currentTime;return}
        let dt = min(0.05,currentTime-previous);previous = currentTime
        if !started || pausedGame || finished {return}
        elapsed+=dt;clock-=dt;spawn+=dt
        Store.shared.addTime(game,dt)
        if clock<=0 {endGame();return}
        for id in fighters.indices {
            fighters[id].cooldown = max(0,fighters[id].cooldown-dt)
            if !fighters[id].human {bot(id,dt)}
            if !fighters[id].alive {continue}
            let friction:CGFloat = game==6 ? 0.985:0.88
            let speed:CGFloat = [2,19,28].contains(game) ? 118:game==6 ? 92:145
            fighters[id].velocity.dx = fighters[id].velocity.dx*friction+fighters[id].input.dx*speed*CGFloat(dt)*5
            fighters[id].velocity.dy = fighters[id].velocity.dy*friction+fighters[id].input.dy*speed*CGFloat(dt)*5
            let maxSpeed:CGFloat = game==6 ? 175:225
            let length = hypot(fighters[id].velocity.dx,fighters[id].velocity.dy)
            if length>maxSpeed {fighters[id].velocity.dx *= maxSpeed/length;fighters[id].velocity.dy *= maxSpeed/length}
            fighters[id].node.position.x+=fighters[id].velocity.dx*CGFloat(dt);fighters[id].node.position.y+=fighters[id].velocity.dy*CGFloat(dt)
            let position = fighters[id].node.position
            if [3,6,29].contains(game) && distance(position,.zero)>CGFloat(game==29 ? hazard:116) {damage(id,2);fighters[id].node.position = .zero}
            else if !field.insetBy(dx:12,dy:12).contains(position) {
                if [3,6,15,16,26].contains(game) {damage(id,1)}
                fighters[id].node.position.x = max(-252,min(252,position.x));fighters[id].node.position.y = max(-107,min(107,position.y));fighters[id].velocity = CGVector(dx:-fighters[id].velocity.dx*0.3,dy:-fighters[id].velocity.dy*0.3)
            }
        }
        mechanics(dt)
        for id in fighters.indices {if !fighters[id].alive {fighters[id].node.alpha = 0.25}}
        hud?.text = "\(Int(clock)) с    " + fighters.enumerated().map{"\(["🔴","🔵","🟢","🟡"][$0.offset]): \($0.element.score)"}.joined(separator:"     ")
        if game==24 {hud?.text = elapsed<signal ? "Запоминай: \(memoryPattern.map{["⬅️","➡️","⬆️","⬇️"][$0]}.joined())" : "Повтори джойстиком и кнопкой ●: \(memoryPattern.count) шагов"}
        if [3,6,7,8,16,26,29].contains(game) && fighters.filter({$0.alive}).count<=1 && participants>1 {endGame()}
    }
    private func bot(_ id:Int,_ dt:Double){
        guard fighters[id].alive else{return}
        let difficulty = Store.shared.difficulty%3
        if Int(elapsed*Double([2,4,8][difficulty])) == Int((elapsed-dt)*Double([2,4,8][difficulty])) {return}
        var target = CGPoint.zero
        if [1,9,17,20].contains(game) {target = ball?.position ?? .zero}
        else if [5,11,13,25].contains(game),let item = objects.filter({$0.name?.hasPrefix("item")==true}).min(by:{distance($0.position,fighters[id].node.position)<distance($1.position,fighters[id].node.position)}) {target = item.position}
        else if game==12 {target = CGPoint(x:245,y:100)}
        else if [2,15,19,28].contains(game) {target = CGPoint(x:250,y:fighters[id].node.position.y)}
        else if [3,6,8,16,26,29].contains(game) {target = CGPoint(x:CGFloat.random(in:-70...70),y:CGFloat.random(in:-70...70))}
        else if let enemy = fighters.indices.filter({$0 != id && fighters[$0].alive}).min(by:{distance(fighters[$0].node.position,fighters[id].node.position)<distance(fighters[$1].node.position,fighters[id].node.position)}) {target = fighters[enemy].node.position}
        fighters[id].input = unit(from:fighters[id].node.position,to:target)
        if [0,4,10,14,18,21,29].contains(game) && Double.random(in:0...1)<[0.1,0.23,0.42][difficulty] {fire(id)}
        if [1,9,17,20].contains(game) && distance(fighters[id].node.position,target)<45 {fire(id)}
        if game==7 && holder==id {fire(id)}
        if game==23 && elapsed>signal+Double([0.8,0.4,0.12][difficulty]) {fire(id)}
        if game==24 && elapsed>signal+0.3 {fire(id)}
        if game==28 && Double.random(in:0...1)<0.12 {fire(id)}
    }
    private func mechanics(_ dt:Double){
        switch game {
        case 0,4,10,14,18,21: updateShots(dt)
        case 1,9,17,20: updateBall(dt)
        case 2,19,28: race(dt)
        case 3,6: pushArena(dt)
        case 5: snakes(dt)
        case 7: hotPotato(dt)
        case 8: lasers(dt)
        case 11: fishing(dt)
        case 12: maze(dt)
        case 13: collect(dt,kind:"🪙",interval:0.65)
        case 15: parkour(dt)
        case 16: fallingTiles(dt)
        case 22: territory(dt)
        case 23: phase = elapsed>=signal ? 0:1
        case 24: break
        case 25: collect(dt,kind:"🐔",interval:0.7)
        case 26: meteors(dt)
        case 27: chase(dt)
        case 29: hazard = max(35,hazard-dt*1.3);updateShots(dt)
        default: break
        }
    }
    private func updateShots(_ dt:Double){
        for object in objects where object.name?.hasPrefix("shot")==true {
            let owner = Int(object.name!.dropFirst(4)) ?? 0
            let vx = object.userData?["vx"] as? CGFloat ?? 0,vy = object.userData?["vy"] as? CGFloat ?? 0
            object.position.x+=vx*CGFloat(dt);object.position.y+=vy*CGFloat(dt)
            if !field.contains(object.position) || self.objects.contains(where:{$0.name=="wall" && distance($0.position,object.position)<25}) {object.removeFromParent();continue}
            for i in fighters.indices where i != owner && fighters[i].alive && distance(object.position,fighters[i].node.position)<22 {damage(i,1);fighters[owner].score+=1;object.removeFromParent();break}
        }
        objects.removeAll{$0.parent == nil}
    }
    private func updateBall(_ dt:Double){
        guard let ball = ball else{return}
        ball.position.x+=ballVelocity.dx*CGFloat(dt);ball.position.y+=ballVelocity.dy*CGFloat(dt)
        ballVelocity.dx *= 0.997;ballVelocity.dy *= 0.997
        if abs(ball.position.y)>110 {ballVelocity.dy *= -1;ball.position.y = max(-110,min(110,ball.position.y))}
        if abs(ball.position.x)>255 {
            if abs(ball.position.y)<42 {let scorer = ball.position.x>0 ? 0:min(1,participants-1);fighters[scorer].score+=1;ball.position = .zero;ballVelocity = CGVector(dx:CGFloat.random(in:-110...110),dy:CGFloat.random(in:-80...80))}
            else {ballVelocity.dx *= -1;ball.position.x = max(-250,min(250,ball.position.x))}
        }
        for i in fighters.indices where fighters[i].alive && distance(ball.position,fighters[i].node.position)<28 {
            let direction = unit(from:fighters[i].node.position,to:ball.position)
            ballVelocity = CGVector(dx:direction.dx*235+fighters[i].velocity.dx*0.4,dy:direction.dy*235+fighters[i].velocity.dy*0.4)
        }
        if game==9 && ball.position.y>87 && abs(ball.position.x)<80 {fighters[(0..<participants).min(by:{distance(fighters[$0].node.position,ball.position)<distance(fighters[$1].node.position,ball.position)}) ?? 0].score+=1;ball.position = .zero}
        if game==20 && abs(ball.position.x)>230 && abs(ball.position.y)>42 {ballVelocity.dx *= -1}
    }
    private func race(_ dt:Double){
        for i in fighters.indices where fighters[i].alive {
            let p = fighters[i].node.position
            if p.x>235 && fighters[i].target.x<0 {fighters[i].score+=1;fighters[i].target.x = 1;fighters[i].node.position.x = -235}
            else if p.x < -210 {fighters[i].target.x = -1}
            if game==28 && spawn>1.8 {spawn = 0;spawnItem(at:CGPoint(x:CGFloat.random(in:-50...240),y:CGFloat.random(in:-98...98)),kind:"🚧",value:0)}
            for obstacle in objects where obstacle.name=="item0" && distance(obstacle.position,p)<27 {fighters[i].velocity.dx *= -0.55;fighters[i].score = max(0,fighters[i].score-1)}
        }
        if game==19 && spawn>2.4 {spawn = 0;spawnItem(kind:"🪨",value:0)}
    }
    private func pushArena(_ dt:Double){for i in fighters.indices {for j in fighters.indices where j>i && fighters[i].alive && fighters[j].alive && distance(fighters[i].node.position,fighters[j].node.position)<35 {let v = unit(from:fighters[i].node.position,to:fighters[j].node.position);fighters[j].velocity.dx+=v.dx*30;fighters[j].velocity.dy+=v.dy*30;fighters[i].velocity.dx-=v.dx*30;fighters[i].velocity.dy-=v.dy*30}}}
    private func snakes(_ dt:Double){
        if spawn>1.6 {spawn = 0;spawnItem(kind:"🍎")}
        for i in fighters.indices where fighters[i].alive {
            fighters[i].trail.append(fighters[i].node.position)
            if fighters[i].trail.count>max(10,10+fighters[i].score*4) {fighters[i].trail.removeFirst()}
            for j in fighters.indices where j != i && fighters[j].alive && fighters[j].trail.dropLast(5).contains(where:{distance($0,fighters[i].node.position)<11}) {damage(i,1)}
        }
        pickups()
    }
    private func hotPotato(_ dt:Double){hazard-=dt;if hazard<0 {damage(holder,2);holder = (0..<participants).filter{fighters[$0].alive}.randomElement() ?? 0;hazard = 8};fighters[holder].node.setScale(1+CGFloat(0.09*sin(elapsed*14)))}
    private func lasers(_ dt:Double){let x = CGFloat(sin(elapsed*1.7))*245;for i in fighters.indices where fighters[i].alive && abs(fighters[i].node.position.x-x)<12 {damage(i,1)};childNode(withName:"laser")?.removeFromParent();let beam = SKShapeNode(rectOf:CGSize(width:6,height:240));beam.fillColor = .systemRed;beam.strokeColor = .clear;beam.position = CGPoint(x:x,y:0);beam.name = "laser";addChild(beam)}
    private func fishing(_ dt:Double){if spawn>1 {spawn = 0;spawnItem(kind:["🐟","🐠","🐡"].randomElement()!,value:Int.random(in:1...3))};for item in objects where item.name?.hasPrefix("item")==true {item.position.x+=CGFloat(sin(elapsed))*CGFloat(dt)*30};pickups()}
    private func maze(_ dt:Double){for i in fighters.indices where fighters[i].alive {let p = fighters[i].node.position;if p.x>225 && p.y>75 {fighters[i].score+=3;fighters[i].node.position = CGPoint(x:-230,y:-95)};for wall in objects where wall.name=="wall" && distance(wall.position,p)<18 {fighters[i].node.position.x-=fighters[i].velocity.dx*CGFloat(dt);fighters[i].node.position.y-=fighters[i].velocity.dy*CGFloat(dt)}}}
    private func collect(_ dt:Double,kind:String,interval:Double){if spawn>interval {spawn = 0;spawnItem(kind:kind)};pickups()}
    private func pickups(){for item in objects where item.name?.hasPrefix("item")==true {for i in fighters.indices where fighters[i].alive && distance(item.position,fighters[i].node.position)<26 {fighters[i].score+=Int(String(item.name?.dropFirst(4) ?? "1")) ?? 1;item.removeFromParent();break}};objects.removeAll{$0.parent == nil}}
    private func parkour(_ dt:Double){for i in fighters.indices where fighters[i].alive {if fighters[i].node.position.x>235 {fighters[i].score+=3;fighters[i].node.position.x = -235};if abs(fighters[i].node.position.x.truncatingRemainder(dividingBy:95))<8 && abs(fighters[i].node.position.y)<25 {fighters[i].velocity.dx *= -0.5}}}
    private func fallingTiles(_ dt:Double){for i in fighters.indices where fighters[i].alive {let p = fighters[i].node.position;let x = Int((p.x+275)/46),y = Int((p.y+115)/46);let key = x*5+y;tiles[key,default:0]+=1;if tiles[key,default:0]>55 {childNode(withName:"tile\(key)")?.removeFromParent();damage(i,1)}}}
    private func territory(_ dt:Double){for i in fighters.indices where fighters[i].alive {let p = fighters[i].node.position;let key = Int((p.x+270)/45)*10+Int((p.y+125)/42);if tiles[key] != i {tiles[key] = i;fighters[i].score+=1;let paint = SKShapeNode(rectOf:CGSize(width:42,height:39));paint.fillColor = SKColor.players[i].withAlphaComponent(0.4);paint.strokeColor = .clear;paint.position = CGPoint(x:CGFloat(key/10)*45-248,y:CGFloat(key%10)*42-104);paint.zPosition = -1;addChild(paint)}}}
    private func meteors(_ dt:Double){if spawn>0.55 {spawn = 0;spawnItem(at:CGPoint(x:CGFloat.random(in:-250...250),y:116),kind:"☄️",value:0)};for item in objects where item.name=="item0" {item.position.y-=CGFloat(dt*155);if item.position.y < -115 {item.removeFromParent()};for i in fighters.indices where fighters[i].alive && distance(item.position,fighters[i].node.position)<23 {damage(i,1);item.removeFromParent()}};objects.removeAll{$0.parent == nil}}
    private func chase(_ dt:Double){if participants<2{return};for i in 1..<participants where fighters[i].alive && distance(fighters[0].node.position,fighters[i].node.position)<32 {fighters[0].score+=1;fighters[i].score-=1;fighters[i].node.position = CGPoint(x:CGFloat.random(in:-190...190),y:CGFloat.random(in:-75...75))};if elapsed.truncatingRemainder(dividingBy:8)<dt {fighters[0].score-=1}}
    private func damage(_ id:Int,_ amount:Int){guard fighters[id].alive && fighters[id].cooldown <= 0 else{return};fighters[id].health-=amount;fighters[id].cooldown = 0.7;fighters[id].node.run(.sequence([.fadeAlpha(to:0.3,duration:0.1),.fadeAlpha(to:1,duration:0.1)]));if fighters[id].health<=0 {fighters[id].alive = false;for j in fighters.indices where j != id && fighters[j].alive {fighters[j].score+=1}}}
    private func endGame(){guard !finished else{return};finished = true;let order = fighters.indices.sorted{fighters[$0].score == fighters[$1].score ? fighters[$0].health>fighters[$1].health : fighters[$0].score>fighters[$1].score};Store.shared.record(order[0]);tournament?.award(order)
        let shade = SKShapeNode(rectOf:CGSize(width:620,height:315),cornerRadius:26);shade.fillColor = .black.withAlphaComponent(0.96);shade.strokeColor = .systemYellow;shade.zPosition = 30;addChild(shade)
        let title = label("🏆  ПОБЕДИЛ \(["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ"][order[0]])",at:CGPoint(x:0,y:116),size:25,color:SKColor.players[order[0]]);title.zPosition = 31
        for (rank,id) in order.enumerated(){let line = label("\(rank+1). \(["Красный","Синий","Зелёный","Жёлтый"][id]) — \(fighters[id].score)",at:CGPoint(x:0,y:75-CGFloat(rank)*26),size:16);line.zPosition = 31}
        if let tournament = tournament {
            let score = label("ТУРНИР \(tournament.round)/\(tournament.games.count): \(tournament.scores.map(String.init).joined(separator:" • "))",at:CGPoint(x:0,y:-43),size:14);score.zPosition = 31
            if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
        }
        menuButton("ИГРАТЬ СНОВА",at:CGPoint(x:-195,y:-117)){[weak self] in guard let self = self else{return};self.controller?.show(PlayScene(size:self.size,controller:self.controller!,game:self.game,humans:self.humans,bots:self.bots))}
        menuButton("СЛЕДУЮЩАЯ",at:CGPoint(x:0,y:-117)){[weak self] in guard let self = self else{return};let index = self.tournament?.round ?? (self.game+1)%30;let next = self.tournament?.games.indices.contains(index)==true ? self.tournament!.games[index] : (self.game+1)%30;self.controller?.show(PlayScene(size:self.size,controller:self.controller!,game:next,humans:self.humans,bots:self.bots,tournament:self.tournament))}
        menuButton("МЕНЮ",at:CGPoint(x:195,y:-117)){[weak self] in self?.controller?.openMenu()}
    }
    private func distance(_ a:CGPoint,_ b:CGPoint)->CGFloat {hypot(a.x-b.x,a.y-b.y)}
    private func unit(from a:CGPoint,to b:CGPoint)->CGVector {let x = b.x-a.x,y = b.y-a.y,m = max(1,hypot(x,y));return CGVector(dx:x/m,dy:y/m)}
}
