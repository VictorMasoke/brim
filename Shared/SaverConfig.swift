import Foundation

/// What the screen saver shows. Brim writes it into the installed Brim.saver as config.json.
struct SaverConfig: Codable {
    var face: WatchFace
    var caption: Bool

    enum CodingKeys: String, CodingKey { case face, caption }
    init(face: WatchFace, caption: Bool) { self.face = face; self.caption = caption }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        face = WatchFace(rawValue: (try? c.decode(String.self, forKey: .face)) ?? "") ?? .seraph
        caption = (try? c.decode(Bool.self, forKey: .caption)) ?? true
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(face.rawValue, forKey: .face); try c.encode(caption, forKey: .caption)
    }
    static func load(from bundle: Bundle) -> SaverConfig {
        guard let url = bundle.url(forResource: "config", withExtension: "json"), let data = try? Data(contentsOf: url),
              let c = try? JSONDecoder().decode(SaverConfig.self, from: data) else { return SaverConfig(face: .seraph, caption: true) }
        return c
    }
}
