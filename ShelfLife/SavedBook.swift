//
//  SavedBook.swift
//  ShelfLife
//
//  Created by Karzhaubay Bakdaulet on 10.12.2026.
//

import CoreData
import Foundation

@objc(SavedBook)
final class SavedBook: NSManagedObject {
    @NSManaged var author: String
    @NSManaged var coverId: NSNumber?
    @NSManaged var currentPage: Int64
    @NSManaged var dateAdded: Date
    @NSManaged var finishedAt: Date?
    @NSManaged var notes: String?
    @NSManaged var pages: NSNumber?
    @NSManaged var statusValue: Int16
    @NSManaged var title: String
    @NSManaged var workKey: String

    var book: Book {
        Book(workKey: workKey,
             title: title,
             author: author,
             coverId: coverId?.intValue,
             pages: pages?.intValue)
    }

    var readingStatus: ReadingStatus {
        ReadingStatus(rawValue: statusValue) ?? .wantToRead
    }
}
