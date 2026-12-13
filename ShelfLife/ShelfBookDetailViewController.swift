//
//  ShelfBookDetailViewController.swift
//  ShelfLife
//
//  Created by Karzhaubay Bakdaulet on 10.12.2026.
//

import UIKit
import SnapKit

final class ShelfBookDetailViewController: UIViewController {
    private let savedBook: SavedBook
    private let coreDataManager: CoreDataManager
    private let totalPages: Int?
    private var selectedStatus: ReadingStatus

    private let coverImageView = UIImageView(image: UIImage(systemName: "book.closed"))
    private let statusButton: UIButton = {
        var configuration = UIButton.Configuration.tinted()
        configuration.image = UIImage(systemName: "chevron.up.chevron.down")
        configuration.imagePlacement = .trailing
        configuration.imagePadding = 8
        return UIButton(configuration: configuration)
    }()
    private let pageField = UITextField()
    private let progressView = UIProgressView(progressViewStyle: .default)
    private lazy var progressLabel = makeLabel(style: .subheadline, color: .secondaryLabel)
    private lazy var pageErrorLabel = makeLabel(style: .footnote, color: .systemRed)
    private let notesView = UITextView()
    private lazy var descriptionLabel = makeLabel(style: .body, color: .secondaryLabel)

    init(savedBook: SavedBook, coreDataManager: CoreDataManager) {
        self.savedBook = savedBook
        self.coreDataManager = coreDataManager
        totalPages = savedBook.book.pages.flatMap { $0 > 0 ? $0 : nil }
        selectedStatus = savedBook.readingStatus
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Book Details"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .save, target: self, action: #selector(saveChanges)
        )
        view.backgroundColor = .systemBackground

        let book = savedBook.book
        setupLayout(for: book)
        updateStatusMenu()
        updateSaveButton()
        loadBookContent(for: book)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateProgress(animated: animated)
    }

    private func setupLayout(for book: Book) {
        let scrollView = UIScrollView()
        scrollView.keyboardDismissMode = .interactive
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10

        view.addSubview(scrollView)
        scrollView.addSubview(stack)
        scrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalTo(view.safeAreaLayoutGuide)
            make.bottom.equalTo(view.keyboardLayoutGuide.snp.top)
        }
        stack.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide).inset(20)
            make.width.equalTo(scrollView.frameLayoutGuide).offset(-40)
        }

        let coverContainer = UIView()
        coverImageView.contentMode = .center
        coverImageView.tintColor = .secondaryLabel
        coverImageView.backgroundColor = .secondarySystemBackground
        coverImageView.layer.cornerRadius = 8
        coverImageView.clipsToBounds = true
        coverContainer.addSubview(coverImageView)
        coverImageView.snp.makeConstraints { make in
            make.top.bottom.centerX.equalToSuperview()
            make.width.equalTo(112)
            make.height.equalTo(168)
        }
        stack.addArrangedSubview(coverContainer)
        stack.setCustomSpacing(16, after: coverContainer)

        let titleLabel = makeLabel(book.title, style: .title2)
        titleLabel.textAlignment = .center
        titleLabel.accessibilityTraits.insert(.header)
        stack.addArrangedSubview(titleLabel)

        let authorLabel = makeLabel(book.author, style: .subheadline, color: .secondaryLabel)
        authorLabel.textAlignment = .center
        stack.addArrangedSubview(authorLabel)
        if let pages = totalPages {
            let pagesLabel = makeLabel("\(pages) pages", style: .subheadline, color: .secondaryLabel)
            pagesLabel.textAlignment = .center
            stack.addArrangedSubview(pagesLabel)
            stack.setCustomSpacing(24, after: pagesLabel)
        } else {
            stack.setCustomSpacing(24, after: authorLabel)
        }

        stack.addArrangedSubview(makeLabel("Reading status", style: .headline))
        statusButton.showsMenuAsPrimaryAction = true
        statusButton.accessibilityLabel = "Reading status"
        statusButton.contentHorizontalAlignment = .leading
        stack.addArrangedSubview(statusButton)
        stack.setCustomSpacing(20, after: statusButton)

        setupProgress(in: stack)

        stack.addArrangedSubview(makeLabel("Notes", style: .headline))
        notesView.text = savedBook.notes ?? ""
        notesView.accessibilityLabel = "Notes"
        notesView.font = .preferredFont(forTextStyle: .body)
        notesView.adjustsFontForContentSizeCategory = true
        notesView.backgroundColor = .secondarySystemBackground
        notesView.layer.cornerRadius = 8
        notesView.textContainerInset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)
        notesView.delegate = self
        stack.addArrangedSubview(notesView)
        notesView.snp.makeConstraints { make in
            make.height.equalTo(120)
        }
        stack.setCustomSpacing(24, after: notesView)

        stack.addArrangedSubview(makeLabel("Description", style: .headline))
        descriptionLabel.text = "Loading description…"
        stack.addArrangedSubview(descriptionLabel)
    }

    private func setupProgress(in stack: UIStackView) {
        let pageLabel = makeLabel("Current page", style: .headline)
        pageLabel.isAccessibilityElement = false
        stack.addArrangedSubview(pageLabel)

        pageField.text = String(savedBook.currentPage)
        pageField.accessibilityLabel = "Current page"
        pageField.accessibilityIdentifier = "shelf.detail.currentPage"
        pageField.font = .preferredFont(forTextStyle: .body)
        pageField.adjustsFontForContentSizeCategory = true
        pageField.keyboardType = .numberPad
        pageField.borderStyle = .roundedRect
        pageField.addTarget(self, action: #selector(pageDidChange), for: .editingChanged)
        stack.addArrangedSubview(pageField)

        pageErrorLabel.isHidden = true
        stack.addArrangedSubview(pageErrorLabel)

        progressLabel.text = progressText
        stack.addArrangedSubview(progressLabel)
        progressView.isAccessibilityElement = false
        progressView.isHidden = totalPages == nil
        stack.addArrangedSubview(progressView)
        stack.setCustomSpacing(20, after: progressView.isHidden ? progressLabel : progressView)
    }

    private func makeLabel(
        _ text: String? = nil, style: UIFont.TextStyle, color: UIColor = .label
    ) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.numberOfLines = 0
        return label
    }

    private func updateStatusMenu() {
        let actions = ReadingStatus.shelfStatuses.map { status in
            UIAction(title: status.shelfTitle, state: status == selectedStatus ? .on : .off) { [weak self] _ in
                self?.selectedStatus = status
                self?.updateStatusMenu()
                self?.updateSaveButton()
            }
        }
        statusButton.menu = UIMenu(options: .singleSelection, children: actions)
        statusButton.configuration?.title = selectedStatus.shelfTitle
        statusButton.accessibilityValue = selectedStatus.shelfTitle
    }

    private var editedNotes: String? {
        guard let text = notesView.text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return text
    }

    private var editedPage: Int? {
        let text = pageField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let page = text.isEmpty ? 0 : Int(text), page >= 0, page <= (totalPages ?? Int.max) else {
            return nil
        }
        return page
    }

    private var progressText: String {
        if let totalPages {
            return "\(savedBook.currentPage) of \(totalPages) pages read"
        }
        return "Pages read: \(savedBook.currentPage). Total pages unavailable."
    }

    private func updateProgress(animated: Bool) {
        progressLabel.text = progressText
        guard let totalPages else { return }
        let progress = Float(savedBook.currentPage) / Float(totalPages)
        progressView.setProgress(progress, animated: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    @objc private func pageDidChange() {
        if let totalPages {
            pageErrorLabel.text = "Enter a page number from 0 to \(totalPages)."
        } else {
            pageErrorLabel.text = "Enter a whole page number of 0 or more."
        }
        pageErrorLabel.isHidden = editedPage != nil
        updateSaveButton()
    }

    private func updateSaveButton() {
        guard let editedPage else {
            navigationItem.rightBarButtonItem?.isEnabled = false
            return
        }
        navigationItem.rightBarButtonItem?.isEnabled = selectedStatus != savedBook.readingStatus
            || editedNotes != savedBook.notes || Int64(editedPage) != savedBook.currentPage
    }

    @objc private func saveChanges() {
        guard let editedPage else { return }
        let wasFinished = savedBook.readingStatus == .finished
        do {
            try coreDataManager.update(savedBook, status: selectedStatus, notes: editedNotes, currentPage: editedPage)
            pageField.text = String(savedBook.currentPage)
            view.endEditing(true)
            updateProgress(animated: true)
            updateSaveButton()
            if !wasFinished && savedBook.readingStatus == .finished {
                showConfetti()
            }
        } catch {
            let alert = UIAlertController(
                title: "Couldn't Save Changes", message: "Please try again.", preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }

    private func loadBookContent(for book: Book) {
        if let coverURL = NetworkService.coverURL(coverId: book.coverId) {
            Task { [weak self] in
                guard let image = await ImageLoader.shared.load(from: coverURL) else { return }
                self?.coverImageView.contentMode = .scaleAspectFill
                self?.coverImageView.image = image
            }
        }

        Task { [weak self] in
            do {
                let description = try await NetworkService.shared.fetchDescription(workKey: book.workKey)?
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if let description, !description.isEmpty {
                    self?.descriptionLabel.text = description
                } else {
                    self?.descriptionLabel.text = "No description available."
                }
            } catch {
                self?.descriptionLabel.text = "Couldn't load the description."
            }
        }
    }
}

extension ShelfBookDetailViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        updateSaveButton()
    }
}
