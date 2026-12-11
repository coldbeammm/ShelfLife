//
//  SearchViewController.swift
//  ShelfLife
//
//  Created by Еркебулан Кенжегали on 10.12.2026.
//
import UIKit
import SnapKit

final class SearchViewController: UIViewController {

    // MARK: - Data
    private var books: [Book] = []
    private var searchTask: Task<Void, Never>?

    // MARK: - UI elements
    private let tableView = UITableView()
    private let searchController = UISearchController(searchResultsController: nil)
    private let activityIndicator = UIActivityIndicatorView(style: .large)

    private let messageLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupSearch()
        setupTableView()
        setupLayout()
        showMessage("Find a book by title or author")
    }

    // MARK: - Setup
    private func setupSearch() {
        searchController.searchBar.placeholder = "Search books"
        searchController.searchBar.delegate = self
        searchController.obscuresBackgroundDuringPresentation = false
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
    }

    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(BookCell.self, forCellReuseIdentifier: BookCell.reuseId)
        tableView.keyboardDismissMode = .onDrag
    }

    private func setupLayout() {
        view.addSubview(tableView)
        view.addSubview(activityIndicator)
        view.addSubview(messageLabel)

        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        activityIndicator.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
        messageLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(32)
        }
    }

    // MARK: - Search
    private func search(_ query: String) {
        searchTask?.cancel()
        showMessage(nil)
        activityIndicator.startAnimating()

        searchTask = Task {
            do {
                let result = try await NetworkService.shared.searchBooks(query: query)
                guard !Task.isCancelled else { return }
                books = result
                tableView.reloadData()
                showMessage(result.isEmpty ? "Nothing found" : nil)
            } catch {
                guard !Task.isCancelled else { return }
                books = []
                tableView.reloadData()
                showMessage("Couldn't load books. Check your internet connection.")
            }
            activityIndicator.stopAnimating()
        }
    }

    private func showMessage(_ text: String?) {
        messageLabel.text = text
        messageLabel.isHidden = (text == nil)
    }
}

// MARK: - UISearchBarDelegate
extension SearchViewController: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        guard let query = searchBar.text?.trimmingCharacters(in: .whitespaces),
              !query.isEmpty else { return }
        searchBar.resignFirstResponder()
        search(query)
    }
}

// MARK: - UITableViewDataSource, UITableViewDelegate
extension SearchViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        books.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: BookCell.reuseId,
                                                 for: indexPath) as! BookCell
        cell.configure(with: books[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let detail = BookDetailViewController(book: books[indexPath.row])
        navigationController?.pushViewController(detail, animated: true)
    }
}
