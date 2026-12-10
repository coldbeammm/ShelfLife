//
//  BookCell.swift
//  ShelfLife
//
//  Created by Еркебулан Кенжегали on 10.12.2026.
//

import UIKit
import SnapKit

final class BookCell: UITableViewCell {

    static let reuseId = "BookCell"

    // MARK: - elements
    private let coverImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 6
        imageView.backgroundColor = .secondarySystemBackground
        imageView.tintColor = .systemGray3
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.numberOfLines = 2
        return label
    }()

    private let authorLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        return label
    }()

    private var imageTask: Task<Void, Never>?

    // MARK: - cell creating
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - snapkit
    private func setupLayout() {
        contentView.addSubview(coverImageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(authorLabel)

        coverImageView.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(16)
            make.top.bottom.equalToSuperview().inset(8)
            make.width.equalTo(50)
            make.height.equalTo(75)
        }

        titleLabel.snp.makeConstraints { make in
            make.leading.equalTo(coverImageView.snp.trailing).offset(12)
            make.trailing.equalToSuperview().inset(16)
            make.top.equalTo(coverImageView)
        }

        authorLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(titleLabel)
            make.top.equalTo(titleLabel.snp.bottom).offset(4)
        }
    }

    // MARK: - filling data
    func configure(with book: Book) {
        titleLabel.text = book.title
        authorLabel.text = book.author
        coverImageView.image = UIImage(systemName: "book.closed")   // заглушка

        guard let url = NetworkService.coverURL(coverId: book.coverId) else { return }

        imageTask = Task { [weak self] in
            let image = await ImageLoader.shared.load(from: url)
            guard !Task.isCancelled, let image else { return }
            self?.coverImageView.image = image
        }
    }

    // MARK: - reuse
    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        imageTask = nil
        coverImageView.image = nil
    }
}
