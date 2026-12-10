//
//  CoreDataManager.swift
//  ShelfLife
//
//  Created by Karzhaubay Bakdaulet on 10.12.2026.
//

import CoreData
import Foundation

@MainActor
final class CoreDataManager {
    static let shared = CoreDataManager()

    private enum ShelfError: LocalizedError {
        case invalidWorkKey
        case bookUnavailable

        var errorDescription: String? {
            switch self {
            case .invalidWorkKey: "The book is missing an Open Library ID."
            case .bookUnavailable: "This book is no longer available on your shelf."
            }
        }
    }

    private let container: NSPersistentContainer
    private let storeError: Error?

    init(inMemory: Bool = false, storeURL: URL? = nil) {
        let container = NSPersistentContainer(name: "ShelfLife")
        let description = storeURL.map(NSPersistentStoreDescription.init(url:))
            ?? container.persistentStoreDescriptions[0]
        if inMemory {
            description.type = NSInMemoryStoreType
            description.url = nil
        }
        description.shouldAddStoreAsynchronously = false
        description.shouldMigrateStoreAutomatically = true
        description.shouldInferMappingModelAutomatically = true
        container.persistentStoreDescriptions = [description]

        var loadError: Error?
        container.loadPersistentStores { _, error in
            loadError = error
        }
        self.container = container
        storeError = loadError
    }

    func add(book: Book, status: ReadingStatus, notes: String? = nil) throws {
        let context = try readyContext()
        let key = try canonicalWorkKey(book.workKey)
        let existing = try context.fetch(request(for: key)).first
        let savedBook = existing ?? SavedBook(context: context)

        if existing == nil {
            savedBook.dateAdded = .now
        }
        savedBook.workKey = key
        savedBook.title = book.title
        savedBook.author = book.author
        savedBook.coverId = book.coverId.map(NSNumber.init(value:))
        savedBook.pages = book.pages.map(NSNumber.init(value:))
        setStatus(status, on: savedBook)
        if let notes {
            savedBook.notes = notes
        }
        try save(context)
    }

    func fetch(status: ReadingStatus) throws -> [SavedBook] {
        let context = try readyContext()
        let request = NSFetchRequest<SavedBook>(entityName: "SavedBook")
        request.predicate = NSPredicate(format: "%K == %d", #keyPath(SavedBook.statusValue), Int(status.rawValue))
        request.sortDescriptors = [
            NSSortDescriptor(key: #keyPath(SavedBook.dateAdded), ascending: false),
            NSSortDescriptor(key: #keyPath(SavedBook.workKey), ascending: true)
        ]
        return try context.fetch(request)
    }

    func isSaved(workKey: String) throws -> Bool {
        let context = try readyContext()
        let key = try canonicalWorkKey(workKey)
        return try context.count(for: request(for: key)) > 0
    }

    func countFinishedBooks(in year: DateInterval) throws -> Int {
        let context = try readyContext()
        let request = NSFetchRequest<SavedBook>(entityName: "SavedBook")
        request.predicate = NSPredicate(
            format: "%K == %d AND %K >= %@ AND %K < %@",
            #keyPath(SavedBook.statusValue), Int(ReadingStatus.finished.rawValue),
            #keyPath(SavedBook.finishedAt), year.start as NSDate,
            #keyPath(SavedBook.finishedAt), year.end as NSDate
        )
        return try context.count(for: request)
    }

    func updatePage(_ savedBook: SavedBook, currentPage: Int) throws {
        let context = try context(for: savedBook)
        setPage(currentPage, on: savedBook)
        try save(context)
    }

    func changeStatus(_ savedBook: SavedBook, to status: ReadingStatus) throws {
        let context = try context(for: savedBook)
        setStatus(status, on: savedBook)
        try save(context)
    }

    func update(
        _ savedBook: SavedBook, status: ReadingStatus, notes: String?, currentPage: Int? = nil
    ) throws {
        let context = try context(for: savedBook)
        setStatus(status, on: savedBook)
        if let currentPage {
            setPage(currentPage, on: savedBook)
        }
        savedBook.notes = notes
        try save(context)
    }

    private func setStatus(_ status: ReadingStatus, on savedBook: SavedBook) {
        guard status.rawValue != savedBook.statusValue else { return }
        savedBook.statusValue = status.rawValue
        savedBook.finishedAt = status == .finished ? .now : nil
    }

    private func setPage(_ page: Int, on savedBook: SavedBook) {
        let maximum = savedBook.pages.map { max(0, $0.int64Value) } ?? .max
        savedBook.currentPage = min(max(0, Int64(clamping: page)), maximum)
    }

    private func context(for savedBook: SavedBook) throws -> NSManagedObjectContext {
        let context = try readyContext()
        guard savedBook.managedObjectContext === context, !savedBook.isDeleted else {
            throw ShelfError.bookUnavailable
        }
        return context
    }

    private func readyContext() throws -> NSManagedObjectContext {
        if let storeError {
            throw storeError
        }
        return container.viewContext
    }

    private func canonicalWorkKey(_ workKey: String) throws -> String {
        let key = workKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefix = "/works/"
        let identifier = key.hasPrefix(prefix) ? String(key.dropFirst(prefix.count)) : key
        guard !identifier.isEmpty, !identifier.contains("/") else {
            throw ShelfError.invalidWorkKey
        }
        return prefix + identifier
    }

    private func request(for workKey: String) -> NSFetchRequest<SavedBook> {
        let request = NSFetchRequest<SavedBook>(entityName: "SavedBook")
        request.predicate = NSPredicate(format: "%K == %@", #keyPath(SavedBook.workKey), workKey)
        request.fetchLimit = 1
        return request
    }

    private func save(_ context: NSManagedObjectContext) throws {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
