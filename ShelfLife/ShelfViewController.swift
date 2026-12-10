//
//  ShelfViewController.swift
//  ShelfLife
//
//  Created by Karzhaubay Bakdaulet on 10.12.2026.
//

import UIKit
import SnapKit

final class ShelfViewController: UIViewController {
    private let coreDataManager: CoreDataManager
    private let statuses = ReadingStatus.shelfStatuses
    private var savedBooks: [SavedBook] = []

    private let statusControl = UISegmentedControl(items: ReadingStatus.shelfStatuses.map(\.shelfTitle))
    private let tableView = UITableView()
    private let messageView = UIView()
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    init(coreDataManager: CoreDataManager? = nil) {
        self.coreDataManager = coreDataManager ?? .shared
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureViews()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadShelf()
    }

    private func configureViews() {
        statusControl.selectedSegmentIndex = 0
        statusControl.accessibilityLabel = "Reading status"
        statusControl.accessibilityIdentifier = "shelf.statusFilter"
        statusControl.addTarget(self, action: #selector(reloadShelf), for: .valueChanged)

        tableView.accessibilityIdentifier = "shelf.books"
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(BookCell.self, forCellReuseIdentifier: BookCell.reuseId)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 92
        tableView.tableFooterView = UIView()

        view.addSubview(statusControl)
        view.addSubview(tableView)
        messageView.addSubview(messageLabel)

        statusControl.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(12)
            make.leading.trailing.equalTo(view.layoutMarginsGuide)
        }
        tableView.snp.makeConstraints { make in
            make.top.equalTo(statusControl.snp.bottom).offset(12)
            make.leading.trailing.bottom.equalTo(view.safeAreaLayoutGuide)
        }
        messageLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(24)
        }
    }

    @objc private func reloadShelf() {
        let status = statuses[statusControl.selectedSegmentIndex]
        do {
            savedBooks = try coreDataManager.fetch(status: status)
            messageLabel.text = savedBooks.isEmpty ? status.emptyShelfMessage : nil
        } catch {
            savedBooks = []
            messageLabel.text = "Couldn't load your shelf."
        }
        tableView.backgroundView = messageLabel.text == nil ? nil : messageView
        tableView.reloadData()
    }
}

extension ShelfViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        savedBooks.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: BookCell.reuseId, for: indexPath) as! BookCell
        cell.configure(with: savedBooks[indexPath.row].book)
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let detail = ShelfBookDetailViewController(
            savedBook: savedBooks[indexPath.row],
            coreDataManager: coreDataManager
        )
        navigationController?.pushViewController(detail, animated: true)
    }
}

extension ReadingStatus {
    static let shelfStatuses: [ReadingStatus] = [.wantToRead, .reading, .finished]

    var shelfTitle: String {
        switch self {
        case .wantToRead: "Want to Read"
        case .reading: "Reading"
        case .finished: "Finished"
        }
    }

    fileprivate var emptyShelfMessage: String {
        switch self {
        case .wantToRead: "No books on your reading list yet."
        case .reading: "No books marked as reading."
        case .finished: "No finished books yet."
        }
    }
}
