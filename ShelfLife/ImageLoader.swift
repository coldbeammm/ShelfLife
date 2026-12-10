//
//  ImageLoader.swift
//  ShelfLife
//
//  Created by Еркебулан Кенжегали on 10.12.2026.
//

import UIKit

final class ImageLoader {
    static let shared = ImageLoader()
    private init() {}

    private let cache = NSCache<NSURL, UIImage>()

    func load(from url: URL) async -> UIImage? {
        if let cached = cache.object(forKey: url as NSURL) {
            return cached
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let image = UIImage(data: data) else { return nil }
            cache.setObject(image, forKey: url as NSURL)   // 3. Кладём в альбом
            return image
        } catch {
            return nil
        }
    }
}
