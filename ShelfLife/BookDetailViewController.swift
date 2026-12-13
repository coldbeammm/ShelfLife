//
//  BookDetailViewController.swift
//  ShelfLife
//
//  Created by Еркебулан Кенжегали on 11.12.2026.
//

import UIKit
import SnapKit

final class BookDetailViewController: UIViewController {

    // MARK: - Data
    private let book: Book

    // MARK: - UI elements
    private let scrollView = UIScrollView()
    private let contentView = UIView()

    private let coverImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 12
        imageView.backgroundColor = .secondarySystemBackground
        imageView.tintColor = .systemGray3
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .title2)
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private let authorLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        return label
    }()

    private let pagesLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .tertiaryLabel
        label.textAlignment = .center
        return label
    }()

    private let addButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .large
        config.imagePadding = 8
        return UIButton(configuration: config)
    }()

    private let descriptionTitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.text = "About this book"
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private let descriptionSpinner = UIActivityIndicatorView(style: .medium)

    // MARK: - Init
    init(book: Book) {
        self.book = book
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
        addButton.addTarget(self, action: #selector(addButtonTapped), for: .touchUpInside)

        setupLayout()
        fillData()
        updateAddButton()
        loadCover()
        loadDescription()
    }

    // MARK: - Layout
    private func setupLayout() {
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        [coverImageView, titleLabel, authorLabel, pagesLabel, addButton,
         descriptionTitleLabel, descriptionSpinner, descriptionLabel].forEach {
            contentView.addSubview($0)
        }

        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide)
            make.width.equalTo(scrollView.frameLayoutGuide)
        }
        coverImageView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(24)
            make.centerX.equalToSuperview()
            make.width.equalTo(160)
            make.height.equalTo(240)
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(coverImageView.snp.bottom).offset(20)
            make.leading.trailing.equalToSuperview().inset(24)
        }
        authorLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(6)
            make.leading.trailing.equalTo(titleLabel)
        }
        pagesLabel.snp.makeConstraints { make in
            make.top.equalTo(authorLabel.snp.bottom).offset(4)
            make.leading.trailing.equalTo(titleLabel)
        }
        addButton.snp.makeConstraints { make in
            make.top.equalTo(pagesLabel.snp.bottom).offset(20)
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(50)
        }
        descriptionTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(addButton.snp.bottom).offset(28)
            make.leading.trailing.equalToSuperview().inset(24)
        }
        descriptionSpinner.snp.makeConstraints { make in
            make.top.equalTo(descriptionTitleLabel.snp.bottom).offset(12)
            make.leading.equalTo(descriptionTitleLabel)
        }
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(descriptionTitleLabel.snp.bottom).offset(8)
            make.leading.trailing.equalTo(descriptionTitleLabel)
            make.bottom.equalToSuperview().inset(32)
        }
    }

    // MARK: - Data
    private func fillData() {
        titleLabel.text = book.title
        authorLabel.text = book.author
        pagesLabel.text = book.pages.map { "\($0) pages" } ?? "Page count unknown"
        coverImageView.image = UIImage(systemName: "book.closed")
    }

    private func loadCover() {
        guard let url = NetworkService.coverURL(coverId: book.coverId, size: "L") else { return }
        Task {
            if let image = await ImageLoader.shared.load(from: url) {
                coverImageView.image = image
            }
        }
    }

    private func loadDescription() {
        descriptionSpinner.startAnimating()
        Task {
            let text = try? await NetworkService.shared.fetchDescription(workKey: book.workKey)
            descriptionSpinner.stopAnimating()
            descriptionLabel.text = text ?? "No description available."
        }
    }

    // MARK: - Add to shelf
    private var isOnShelf: Bool {
        (try? CoreDataManager.shared.isSaved(workKey: book.workKey)) ?? false
    }

    private func updateAddButton() {
        var config = addButton.configuration
        if isOnShelf {
            config?.title = "On Your Shelf"
            config?.image = UIImage(systemName: "checkmark")
            config?.baseBackgroundColor = .systemGreen
            addButton.isUserInteractionEnabled = false
        } else {
            config?.title = "Add to Shelf"
            config?.image = UIImage(systemName: "plus")
            config?.baseBackgroundColor = .systemBlue
            addButton.isUserInteractionEnabled = true
        }
        addButton.configuration = config
    }

    @objc private func addButtonTapped() {
        let sheet = UIAlertController(title: "Add to Shelf",
                                      message: "Choose a reading status",
                                      preferredStyle: .actionSheet)
        let options: [(String, ReadingStatus)] = [
            ("Want to Read", .wantToRead),
            ("Reading", .reading),
            ("Finished", .finished)
        ]
        for (title, status) in options {
            sheet.addAction(UIAlertAction(title: title, style: .default) { [weak self] _ in
                self?.addToShelf(status)
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }

    private func addToShelf(_ status: ReadingStatus) {
        do {
            try CoreDataManager.shared.add(book: book, status: status)
            playAddedAnimation()
            updateAddButton()
            if status == .finished {
                showConfetti()
            }
        } catch {
            showError(error)
        }
    }

    // MARK: - Animation
    private func playAddedAnimation() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()   // лёгкая вибрация

        UIView.animate(withDuration: 0.15, animations: {
            self.coverImageView.transform = CGAffineTransform(translationX: 0, y: -24)
                .scaledBy(x: 1.08, y: 1.08)
        }, completion: { _ in
            UIView.animate(withDuration: 0.5,
                           delay: 0,
                           usingSpringWithDamping: 0.4,
                           initialSpringVelocity: 0.8,
                           options: [],
                           animations: {
                self.coverImageView.transform = .identity
            })
        })
    }

    private func showError(_ error: Error) {
        let alert = UIAlertController(title: "Couldn't add the book",
                                      message: error.localizedDescription,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
