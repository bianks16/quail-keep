//
//  ImageStore.swift
//  QuailKeep
//
//  Saves photos to the Documents directory; models keep only the filename.
//

import UIKit

enum ImageStore {
    private static var dir: URL {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("QKPhotos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    @discardableResult
    static func save(_ image: UIImage) -> String? {
        let name = UUID().uuidString + ".jpg"
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        let url = dir.appendingPathComponent(name)
        do { try data.write(to: url); return name } catch { return nil }
    }

    static func load(_ name: String?) -> UIImage? {
        guard let name = name else { return nil }
        let url = dir.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func delete(_ name: String?) {
        guard let name = name else { return }
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
    }
}
