//
//  GoalViewController.swift
//  ShelfLife
//
//  Created by Karzhaubay Bakdaulet on 10.12.2026.
//

import UIKit
import SnapKit

final class GoalViewController: UIViewController {
    private let readingStore = CoreDataManager.shared
    private let defaults = UserDefaults.standard
    private let ring = AnnualGoalRingView()
    private let yearLabel = UILabel()
    private let countLabel = UILabel()
    private let countCaption = UILabel()
    private let progressLabel = UILabel()
    private let goalButton = UIButton(configuration: .tinted())

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureViews()
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        refreshGoal()
    }

    private func configureViews() {
        let scrollView = UIScrollView()
        let stack = UIStackView(arrangedSubviews: [yearLabel, ring, progressLabel, goalButton])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 20
        view.addSubview(scrollView)
        scrollView.addSubview(stack)

        scrollView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }
        stack.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide).inset(24)
            make.width.equalTo(scrollView.frameLayoutGuide).offset(-48)
        }

        yearLabel.font = .preferredFont(forTextStyle: .headline)
        yearLabel.adjustsFontForContentSizeCategory = true
        yearLabel.accessibilityTraits.insert(.header)
        countLabel.font = .preferredFont(forTextStyle: .title2)
        countLabel.adjustsFontForContentSizeCategory = true
        countLabel.adjustsFontSizeToFitWidth = true
        countLabel.minimumScaleFactor = 0.5
        countLabel.textAlignment = .center
        countCaption.font = .preferredFont(forTextStyle: .subheadline)
        countCaption.adjustsFontForContentSizeCategory = true
        countCaption.textColor = .secondaryLabel
        countCaption.text = "Books finished"
        progressLabel.font = .preferredFont(forTextStyle: .body)
        progressLabel.adjustsFontForContentSizeCategory = true
        progressLabel.textColor = .secondaryLabel
        progressLabel.textAlignment = .center
        progressLabel.numberOfLines = 0
        goalButton.accessibilityIdentifier = "goal.edit"
        goalButton.addTarget(self, action: #selector(editGoal), for: .touchUpInside)

        let ringLabels = UIStackView(arrangedSubviews: [countLabel, countCaption])
        ringLabels.axis = .vertical
        ringLabels.alignment = .center
        ringLabels.spacing = 4
        ring.addSubview(ringLabels)
        ring.isAccessibilityElement = true
        ring.accessibilityIdentifier = "goal.progress"
        ring.accessibilityLabel = "Books finished this year"

        ring.snp.makeConstraints { make in
            make.size.equalTo(210)
        }
        ringLabels.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.width.lessThanOrEqualToSuperview().inset(24)
        }
    }

    private func goalKey(for year: Int) -> String {
        "annualReadingGoal.\(year)"
    }

    private func refreshGoal() {
        let today = Date()
        let year = calendar.component(.year, from: today)
        let goal = defaults.integer(forKey: goalKey(for: year))
        yearLabel.text = "\(year) Reading Goal"
        goalButton.configuration?.title = goal > 0 ? "Edit Goal" : "Set Goal"

        do {
            guard let yearInterval = calendar.dateInterval(of: .year, for: today) else { return }
            let finished = try readingStore.countFinishedBooks(in: yearInterval)
            countLabel.text = goal > 0 ? "\(finished) / \(goal)" : "\(finished)"
            ring.accessibilityValue = goal > 0 ? "\(finished) of \(goal)" : "\(finished)"
            if goal == 0 {
                progressLabel.text = "Set how many books you want to finish this year."
            } else if finished >= goal {
                progressLabel.text = "Goal reached"
                celebrateIfNeeded(year: year, goal: goal)
            } else {
                let remaining = goal - finished
                progressLabel.text = remaining == 1 ? "1 book to go" : "\(remaining) books to go"
            }
            ring.setProgress(goal > 0 ? CGFloat(finished) / CGFloat(goal) : 0, animated: true)
        } catch {
            countLabel.text = "—"
            ring.accessibilityValue = "Unavailable"
            progressLabel.text = "Couldn't load your reading progress."
            ring.setProgress(0, animated: false)
        }
    }
    
    private func celebrateIfNeeded(year: Int, goal: Int) {
        let key = "celebratedGoal.\(year).\(goal)"
        guard !defaults.bool(forKey: key) else { return }
        defaults.set(true, forKey: key)
        showConfetti()
    }

    @objc private func editGoal() {
        let key = goalKey(for: calendar.component(.year, from: Date()))
        let previousGoal = defaults.integer(forKey: key)
        let alert = UIAlertController(
            title: previousGoal > 0 ? "Edit Reading Goal" : "Set Reading Goal",
            message: "How many books do you want to finish this year?",
            preferredStyle: .alert
        )
        alert.addTextField { field in
            field.placeholder = "Number of books"
            field.accessibilityLabel = "Number of books"
            field.keyboardType = .numberPad
            field.text = previousGoal > 0 ? String(previousGoal) : nil
        }
        guard let field = alert.textFields?.first else { return }
        let save = UIAlertAction(title: "Save", style: .default) { [weak self, weak field] _ in
            guard let text = field?.text, let goal = Int(text), goal > 0 else { return }
            self?.defaults.set(goal, forKey: key)
            self?.refreshGoal()
        }
        save.isEnabled = previousGoal > 0
        field.addAction(UIAction { [weak field, weak save] _ in
            save?.isEnabled = (Int(field?.text ?? "") ?? 0) > 0
        }, for: .editingChanged)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(save)
        present(alert, animated: true)
    }
}

private final class AnnualGoalRingView: UIView {
    private let track = CAShapeLayer()
    private let fill = CAShapeLayer()
    private let lineWidth: CGFloat = 12

    override init(frame: CGRect) {
        super.init(frame: frame)
        for ring in [track, fill] {
            ring.fillColor = nil
            ring.lineWidth = lineWidth
            ring.lineCap = .round
            layer.addSublayer(ring)
        }
        fill.strokeEnd = 0
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: AnnualGoalRingView, _) in
            view.setNeedsLayout()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = (min(bounds.width, bounds.height) - lineWidth) / 2
        guard radius > 0 else { return }
        let path = UIBezierPath(
            arcCenter: center, radius: radius, startAngle: -.pi / 2, endAngle: 3 * .pi / 2, clockwise: true
        ).cgPath
        track.path = path
        fill.path = path
        track.strokeColor = UIColor.systemGray5.resolvedColor(with: traitCollection).cgColor
        fill.strokeColor = UIColor.systemBlue.resolvedColor(with: traitCollection).cgColor
    }

    func setProgress(_ progress: CGFloat, animated: Bool) {
        let target = min(max(progress, 0), 1)
        let previous = fill.presentation()?.strokeEnd ?? fill.strokeEnd
        fill.removeAnimation(forKey: "strokeEnd")
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fill.strokeEnd = target
        CATransaction.commit()

        guard animated, !UIAccessibility.isReduceMotionEnabled, previous != target else { return }
        let animation = CABasicAnimation(keyPath: "strokeEnd")
        animation.fromValue = previous
        animation.toValue = target
        animation.duration = 0.45
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        fill.add(animation, forKey: "strokeEnd")
    }
}
