import UIKit
import SpriteKit

@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = GameController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}

final class GameController: UIViewController {
    let viewSK = SKView()
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var prefersStatusBarHidden: Bool { true }
    override func loadView() { view = viewSK }
    override func viewDidLoad() {
        super.viewDidLoad()
        viewSK.isMultipleTouchEnabled = true
        viewSK.ignoresSiblingOrder = true
        openMenu()
        NotificationCenter.default.addObserver(self, selector: #selector(saveTime), name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(resumeTime), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    @objc private func saveTime() { Store.shared.flushTime(); viewSK.isPaused = true }
    @objc private func resumeTime() { Store.shared.resumeTime(); viewSK.isPaused = false }
    func show(_ scene: SKScene) {
        scene.scaleMode = .resizeFill
        viewSK.presentScene(scene, transition: .fade(withDuration: 0.25))
    }
    func openMenu() { show(MenuScene(size: CGSize(width: 852, height: 393), controller: self)) }
}

struct MiniGame {
    let title: String
    let rule: String
    let symbol: String
    static let all: [MiniGame] = [
        .init(title:"Танковая битва",rule:"Стреляй и уничтожь танки соперников",symbol:"🛡️"),
        .init(title:"Футбол",rule:"Забей мяч в ворота соперника",symbol:"⚽"),
        .init(title:"Автогонки",rule:"Собери круги быстрее соперников",symbol:"🏎️"),
        .init(title:"Сумо",rule:"Вытолкни соперников за круг",symbol:"🥋"),
        .init(title:"Стикманы",rule:"Попадай по соперникам и выживи",symbol:"⚔️"),
        .init(title:"Змейки",rule:"Собирай еду и не сталкивайся",symbol:"🐍"),
        .init(title:"Ледяная арена",rule:"Скользи и вытолкни соперников",symbol:"🧊"),
        .init(title:"Горячая картошка",rule:"Передай бомбу до взрыва",symbol:"💣"),
        .init(title:"Лазерная арена",rule:"Уворачивайся от лазера",symbol:"🔴"),
        .init(title:"Баскетбол",rule:"Бросай мяч в корзину",symbol:"🏀"),
        .init(title:"Космическая битва",rule:"Стреляй по кораблям соперников",symbol:"🚀"),
        .init(title:"Рыбалка",rule:"Лови рыбу, пока идёт время",symbol:"🎣"),
        .init(title:"Лабиринт",rule:"Найди выход первым",symbol:"🧩"),
        .init(title:"Золотая лихорадка",rule:"Собери больше золота",symbol:"🪙"),
        .init(title:"Лучники",rule:"Попади стрелой в соперника",symbol:"🏹"),
        .init(title:"Паркур",rule:"Преодолей трассу первым",symbol:"🏃"),
        .init(title:"Падающие платформы",rule:"Останься на безопасной плитке",symbol:"🟪"),
        .init(title:"Воздушный хоккей",rule:"Забей шайбу в ворота",symbol:"🏒"),
        .init(title:"Морская битва",rule:"Стреляй из корабля и уклоняйся",symbol:"🚢"),
        .init(title:"Гонки на лодках",rule:"Обойди буйки и финишируй",symbol:"🚤"),
        .init(title:"Пинг-понг",rule:"Отбей мяч ракеткой",symbol:"🏓"),
        .init(title:"Снежки",rule:"Попади снежком в соперника",symbol:"⛄"),
        .init(title:"Захват территории",rule:"Закрась больше клеток",symbol:"🎨"),
        .init(title:"Реакция",rule:"Нажми после сигнала первым",symbol:"⚡"),
        .init(title:"Память",rule:"Повтори последовательность цветов",symbol:"🧠"),
        .init(title:"Куриная ферма",rule:"Поймай больше куриц",symbol:"🐔"),
        .init(title:"Метеоритный дождь",rule:"Избегай падающих метеоритов",symbol:"☄️"),
        .init(title:"Полицейская погоня",rule:"Лови беглецов или убегай",symbol:"🚓"),
        .init(title:"Гонки на лошадях",rule:"Перепрыгни барьеры и выиграй",symbol:"🐎"),
        .init(title:"Королевская битва",rule:"Выживи в сужающемся круге",symbol:"👑")
    ]
}

final class Store {
    static let shared = Store()
    private let defaults = UserDefaults.standard
    private var activeSince = Date()
    var theme: Int { get { defaults.integer(forKey:"theme") } set { defaults.set(newValue,forKey:"theme") } }
    var difficulty: Int { get { defaults.integer(forKey:"difficulty") } set { defaults.set(newValue,forKey:"difficulty") } }
    var music: Float { get { defaults.object(forKey:"music") as? Float ?? 0.5 } set { defaults.set(newValue,forKey:"music") } }
    var effects: Float { get { defaults.object(forKey:"effects") as? Float ?? 0.7 } set { defaults.set(newValue,forKey:"effects") } }
    var haptics: Bool { get { defaults.object(forKey:"haptics") as? Bool ?? true } set { defaults.set(newValue,forKey:"haptics") } }
    var controlSize: Int { get { defaults.integer(forKey:"controls") } set { defaults.set(newValue,forKey:"controls") } }
    var totalTime: TimeInterval { defaults.double(forKey:"totalTime") + Date().timeIntervalSince(activeSince) }
    func flushTime() { defaults.set(totalTime,forKey:"totalTime"); activeSince = Date() }
    func resumeTime() { activeSince = Date() }
    func addTime(_ index: Int, _ seconds: Double) { defaults.set(defaults.double(forKey:"time\(index)")+seconds,forKey:"time\(index)") }
    func gameTime(_ index: Int) -> Double { defaults.double(forKey:"time\(index)") }
    func record(_ winner: Int) { defaults.set(defaults.integer(forKey:"matches")+1,forKey:"matches"); defaults.set(defaults.integer(forKey:"win\(winner)")+1,forKey:"win\(winner)") }
    func completeTournament() { defaults.set(defaults.integer(forKey:"tournaments")+1,forKey:"tournaments") }
    var matches: Int { defaults.integer(forKey:"matches") }
    var tournaments: Int { defaults.integer(forKey:"tournaments") }
    func wins(_ id: Int) -> Int { defaults.integer(forKey:"win\(id)") }
}
