import Foundation
import CryptoKit

func unpack() throws {
    let dir = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    guard let value = ProcessInfo.processInfo.environment["INPUT_KEY"],
          let key = Data(base64Encoded: value), key.count == 32 else { exit(1) }
    let raw = try Data(contentsOf: dir.appendingPathComponent("pack.bin"))
    let box = try AES.GCM.SealedBox(combined: raw)
    let opened = try AES.GCM.open(box, using: SymmetricKey(data: key))
    try opened.write(to: dir.appendingPathComponent("campaign.zip"), options: .withoutOverwriting)
}
do { try unpack() } catch { print("Campaign validation failed"); exit(1) }
