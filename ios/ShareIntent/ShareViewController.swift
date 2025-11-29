//
//  ShareViewController.swift
//  ShareIntent
//
//  Created by creatrip1101 on 11/19/25.
//

import UIKit

import UIKit
import UniformTypeIdentifiers

let folders = ["전체", "여행", "맛집", "숙소", "지역", "개발&테스트", "폴더1"]

final class ShareViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UITextViewDelegate {
  // MARK: - UI
  private let overlayView = UIControl()
  private let sheetView = UIView()
  private let grabber = UIView()
  private var folderView: UICollectionView!
  private let noteTitleLabel = UILabel()
  private let noteTextView = UITextView()
  private let notePlaceholderLabel = UILabel()
  private let noteCounterLabel = UILabel()
  private var overlayHeightConstraint: NSLayoutConstraint!
  private var sheetHeightConstraint: NSLayoutConstraint!

  // MARK: - State
  private var sharedURLString: String?
  private var sharedTitle: String?
  private var sharedThumbnailURLString: String?
  private var sheetBottomConstraint: NSLayoutConstraint!
  
  private let sheetHeight: CGFloat = 320
  private var selectedFolderName: String?
  private let noteMaxLength: Int = 200
  
  // MARK: - Lifecycle
  override func loadView() {
    super.loadView()
    loadSharedPrimaryContent()
  }
  
  override func viewDidLoad() {
    super.viewDidLoad()
    setupOverlay()
    setupSheet()

    setupContent()
    presentSheet(animated: true)
    observeKeyboard()
  }
  
  deinit {
    NotificationCenter.default.removeObserver(self)
  }
  
  // MARK: - Load Shared Content
  private func loadSharedPrimaryContent() {
    guard let extensionItems = extensionContext?.inputItems as? [NSExtensionItem] else { return }
    
    // URL 우선 처리, 텍스트 fallback
    for item in extensionItems {
      // 일부 앱은 제목을 attributedContentText로 전달합니다.
      if sharedTitle == nil, let attributed = item.attributedContentText?.string {
        let t = attributed.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { sharedTitle = t }
      }
      for provider in item.attachments ?? [] {
        if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
          provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] value, _ in
            guard let self = self else { return }
            if let url = value as? URL {
              self.sharedURLString = url.absoluteString
              // URL을 확보한 즉시 썸네일 후보 URL을 비동기 추출합니다.
              self.fetchThumbnailURL(from: url) { [weak self] thumbnailURL in
                guard let self = self else { return }
                self.sharedThumbnailURLString = thumbnailURL?.absoluteString
              }
            }
          }
          continue
        }
        if provider.hasItemConformingToTypeIdentifier(UTType.text.identifier) {
          provider.loadItem(forTypeIdentifier: UTType.text.identifier, options: nil) { [weak self] value, _ in
            guard let self = self else { return }
            if let text = value as? String {
              // 일부 앱은 URL과 제목을 텍스트로 함께 보냅니다.
              let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

              // 링크 탐지 시도
              let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
              let match = detector?.matches(in: trimmed, options: [], range: NSRange(location: 0, length: (trimmed as NSString).length)).first
              let detectedURL = match?.url?.absoluteString

              if self.sharedURLString == nil, let detectedURL {
                self.sharedURLString = detectedURL
                if let base = URL(string: detectedURL) {
                  self.fetchThumbnailURL(from: base) { [weak self] thumbnailURL in
                    guard let self = self else { return }
                    self.sharedThumbnailURLString = thumbnailURL?.absoluteString
                  }
                }
              } else if self.sharedURLString == nil, URL(string: trimmed) != nil {
                // 텍스트 자체가 URL인 경우
                self.sharedURLString = trimmed
                if let base = URL(string: trimmed) {
                  self.fetchThumbnailURL(from: base) { [weak self] thumbnailURL in
                    guard let self = self else { return }
                    self.sharedThumbnailURLString = thumbnailURL?.absoluteString
                  }
                }
              }

              // URL 부분을 제외한 텍스트를 제목 후보로 사용
              var titleCandidate: String? = nil
              if let detectedURL, let range = trimmed.range(of: detectedURL) {
                let withoutURL = trimmed.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                if !withoutURL.isEmpty { titleCandidate = withoutURL }
              } else if URL(string: trimmed) == nil {
                // 순수 제목 텍스트
                titleCandidate = trimmed
              }
              if self.sharedTitle == nil, let t = titleCandidate, !t.isEmpty {
                self.sharedTitle = t
              }
            }
          }
          continue
        }
        // 일부 앱이 제목/메타를 propertyList로 줄 수 있음 (선택 구현)
        if provider.hasItemConformingToTypeIdentifier(UTType.propertyList.identifier) {
          provider.loadItem(forTypeIdentifier: UTType.propertyList.identifier, options: nil) { [weak self] value, _ in
            guard let self = self else { return }
            if let dict = value as? NSDictionary,
               let results = dict[NSExtensionJavaScriptPreprocessingResultsKey] as? NSDictionary {
              // results["title"] 등 추출 가능 (앱마다 상이)
              if let title = results["title"] as? String { self.sharedTitle = title }
            }
          }
        }
      }
    }
  }
  
  // MARK: - UI Setup
  private func setupOverlay() {
    view.backgroundColor = .clear
    overlayView.translatesAutoresizingMaskIntoConstraints = false
    // 배경색은 불투명 검정으로 고정하고 alpha로 페이드합니다.
    overlayView.backgroundColor = UIColor.black
    overlayView.alpha = 0.0
    overlayView.addTarget(self, action: #selector(handleCancel), for: .touchUpInside)
    view.addSubview(overlayView)
    overlayHeightConstraint = overlayView.heightAnchor.constraint(equalToConstant: 0)
    NSLayoutConstraint.activate([
      overlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      overlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      overlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      overlayHeightConstraint
    ])
  }
  
  private func setupSheet() {
    sheetView.translatesAutoresizingMaskIntoConstraints = false
    sheetView.backgroundColor = UIColor { trait in
      trait.userInterfaceStyle == .dark
        ? UIColor(red: 28.0 / 255.0, green: 28.0 / 255.0, blue: 30.0 / 255.0, alpha: 1.0)
        : UIColor.white
    }
    sheetView.layer.cornerRadius = 16
    sheetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
    sheetView.layer.masksToBounds = true
    
    grabber.translatesAutoresizingMaskIntoConstraints = false
    grabber.backgroundColor = UIColor.label.withAlphaComponent(0.2)
    grabber.layer.cornerRadius = 2.5
    sheetView.addSubview(grabber)
    
    view.addSubview(sheetView)
    
    sheetBottomConstraint = sheetView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: sheetHeight)
    sheetHeightConstraint = sheetView.heightAnchor.constraint(equalToConstant: sheetHeight)

    NSLayoutConstraint.activate([
      sheetView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      sheetView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      sheetHeightConstraint,
      sheetBottomConstraint,
      
      grabber.topAnchor.constraint(equalTo: sheetView.topAnchor, constant: 8),
      grabber.centerXAnchor.constraint(equalTo: sheetView.centerXAnchor),
      grabber.widthAnchor.constraint(equalToConstant: 44),
      grabber.heightAnchor.constraint(equalToConstant: 5)
    ])
    
    let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
    sheetView.addGestureRecognizer(pan)
  }
  
  private func setupContent() {
    // 메모 섹션 UI 구성
    noteTitleLabel.translatesAutoresizingMaskIntoConstraints = false
    noteTitleLabel.text = "메모"
    noteTitleLabel.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
    noteTitleLabel.textColor = .label
    sheetView.addSubview(noteTitleLabel)

    noteTextView.translatesAutoresizingMaskIntoConstraints = false
    noteTextView.delegate = self
    noteTextView.backgroundColor = UIColor.secondarySystemBackground
    noteTextView.textColor = .label
    noteTextView.font = UIFont.systemFont(ofSize: 14)
    noteTextView.layer.cornerRadius = 8
    noteTextView.layer.masksToBounds = true
    noteTextView.layer.borderWidth = 1
    noteTextView.layer.borderColor = UIColor.separator.cgColor
    noteTextView.textContainerInset = UIEdgeInsets(top: 8, left: 8, bottom: 24, right: 8) // 아래 카운터 영역 확보
    sheetView.addSubview(noteTextView)

    notePlaceholderLabel.translatesAutoresizingMaskIntoConstraints = false
    notePlaceholderLabel.text = "메모를 입력하세요"
    notePlaceholderLabel.textColor = UIColor.placeholderText
    notePlaceholderLabel.font = UIFont.systemFont(ofSize: 14)
    notePlaceholderLabel.isUserInteractionEnabled = false
    noteTextView.addSubview(notePlaceholderLabel)

    noteCounterLabel.translatesAutoresizingMaskIntoConstraints = false
    noteCounterLabel.text = "0/\(noteMaxLength)"
    noteCounterLabel.font = UIFont.systemFont(ofSize: 12)
    noteCounterLabel.textColor = UIColor.secondaryLabel
    sheetView.addSubview(noteCounterLabel)

    // 폴더 선택 영역: 가로 스크롤 컬렉션 뷰
    let layout = UICollectionViewFlowLayout()
    layout.scrollDirection = .horizontal
    layout.minimumLineSpacing = 16
    layout.minimumInteritemSpacing = 8
    layout.sectionInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)

    folderView = UICollectionView(frame: .zero, collectionViewLayout: layout)
    folderView.translatesAutoresizingMaskIntoConstraints = false
    folderView.backgroundColor = .clear
    folderView.showsHorizontalScrollIndicator = false
    folderView.dataSource = self
    folderView.delegate = self
    folderView.register(FolderCell.self, forCellWithReuseIdentifier: FolderCell.reuseIdentifier)

    sheetView.addSubview(folderView)

    NSLayoutConstraint.activate([
      // 폴더 영역 먼저
      folderView.topAnchor.constraint(equalTo: grabber.bottomAnchor, constant: 12),
      folderView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
      folderView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
      folderView.heightAnchor.constraint(equalToConstant: 100),

      // 폴더 아래 메모 섹션
      noteTitleLabel.topAnchor.constraint(equalTo: folderView.bottomAnchor, constant: 12),
      noteTitleLabel.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor, constant: 16),
      noteTitleLabel.trailingAnchor.constraint(lessThanOrEqualTo: sheetView.trailingAnchor, constant: -16),

      noteTextView.topAnchor.constraint(equalTo: noteTitleLabel.bottomAnchor, constant: 8),
      noteTextView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor, constant: 16),
      noteTextView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor, constant: -16),
      noteTextView.heightAnchor.constraint(equalToConstant: 90),

      notePlaceholderLabel.topAnchor.constraint(equalTo: noteTextView.topAnchor, constant: 8),
      notePlaceholderLabel.leadingAnchor.constraint(equalTo: noteTextView.leadingAnchor, constant: 12),

      noteCounterLabel.trailingAnchor.constraint(equalTo: noteTextView.trailingAnchor, constant: -8),
      noteCounterLabel.bottomAnchor.constraint(equalTo: noteTextView.bottomAnchor, constant: -6)
    ])

    folderView.reloadData()
  }
  
  // MARK: - Actions
  @objc private func handleCancel() {
    dismissSheet(animated: true) { [weak self] in
      self?.extensionContext?.cancelRequest(withError: NSError(domain: "Share", code: NSUserCancelledError))
    }
  }
  
  @objc private func handleDone() {
    guard let urlString = sharedURLString, let url = URL(string: urlString) else {
      handleCancel()
      return
    }
    let folderName = selectedFolderName ?? folders.first ?? "전체"
    saveLink(urlString: urlString, title: sharedTitle, url: url, folderName: folderName)
  }
  
  private func saveLink(urlString: String, title: String?, url: URL, folderName: String) {
    let appGroup = "group.com.minylee.dinglink"
    guard let sharedDefaults = UserDefaults(suiteName: appGroup) else {
      finish(cancel: true)
      return
    }

    var payload: [String: Any] = [
      "type": "url",
      "value": urlString,
      "createdAt": ISO8601DateFormatter().string(from: Date())
    ]
    if let t = title { payload["title"] = t }
    payload["folder"] = folderName
    let trimmedNote = noteTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
    if !trimmedNote.isEmpty {
      payload["note"] = trimmedNote
    }
    
    // 1) 썸네일 이미지 URL 기록 (이미지 자체 저장 아님)
    if let thumbnail = sharedThumbnailURLString, !thumbnail.isEmpty {
      payload["thumbnailUrl"] = thumbnail
    }
    
    // 2) 파비콘 URL 기록
    // 정확한 아이콘이 필요하면 앱에서 faviconUrl을 받아 네트워크로 확보하세요.
    if let faviconCandidate = quickFaviconURL(from: url) {
      payload["faviconUrl"] = faviconCandidate.absoluteString
    }
    
    // 3) App Group UserDefaults 큐에 저장
    let id = UUID().uuidString
    payload["id"] = id
    let key = "pendingSharedLinks"
    var pending = sharedDefaults.array(forKey: key) as? [[String: Any]] ?? []
    // 최신 데이터가 맨 앞에 오도록 삽입
    pending.insert(payload, at: 0)
    sharedDefaults.set(pending, forKey: key)
    sharedDefaults.synchronize()
    
    finish(cancel: false)
  }

  // MARK: - UITextViewDelegate (메모 입력)
  func textViewDidChange(_ textView: UITextView) {
    let hasText = !(textView.text ?? "").isEmpty
    notePlaceholderLabel.isHidden = hasText || textView.markedTextRange != nil
    let count = textView.text.count
    noteCounterLabel.text = "\(min(count, noteMaxLength))/\(noteMaxLength)"
    if count > noteMaxLength {
      // 초과 시 잘라내기 (조합 중인 경우는 제외)
      if textView.markedTextRange == nil {
        let limited = String(textView.text.prefix(noteMaxLength))
        textView.text = limited
        noteCounterLabel.text = "\(noteMaxLength)/\(noteMaxLength)"
      }
    }
  }

  func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
    // 한글 등 조합 중 입력은 길이 제한 검사에서 제외
    if textView.markedTextRange != nil { return true }
    guard let current = textView.text, let swiftRange = Range(range, in: current) else { return true }
    let newText = current.replacingCharacters(in: swiftRange, with: text)
    return newText.count <= noteMaxLength
  }

  // MARK: - Thumbnail URL Fetching
  private func fetchThumbnailURL(from url: URL, completion: @escaping (URL?) -> Void) {
    // 네트워크 비용과 시간 제한을 고려하여 매우 짧은 타임아웃으로 HTML 메타 태그만 스캔합니다.
    var request = URLRequest(url: url)
    request.timeoutInterval = 2.0
    request.cachePolicy = .reloadIgnoringLocalCacheData
    request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")

    let config = URLSessionConfiguration.ephemeral
    config.timeoutIntervalForRequest = 2.0
    config.timeoutIntervalForResource = 3.0
    let session = URLSession(configuration: config)

    let task = session.dataTask(with: request) { [weak self] data, response, error in
      guard let self = self else { return }
      guard error == nil, let data, data.count > 0 else {
        completion(nil)
        return
      }
      guard let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
        completion(nil)
        return
      }
      let url = self.extractThumbnailURL(in: html, baseURL: url)
      completion(url)
    }
    task.resume()
  }

  private func extractThumbnailURL(in html: String, baseURL: URL) -> URL? {
    // 대표적인 메타 태그 우선순위: og:image, og:image:secure_url, twitter:image, twitter:image:src
    let patterns: [String] = [
      "<meta[^>]+property=\\\"og:image\\\"[^>]+content=\\\"([^\\\"]+)\\\"",
      "<meta[^>]+property=\\\"og:image:secure_url\\\"[^>]+content=\\\"([^\\\"]+)\\\"",
      "<meta[^>]+name=\\\"twitter:image\\\"[^>]+content=\\\"([^\\\"]+)\\\"",
      "<meta[^>]+name=\\\"twitter:image:src\\\"[^>]+content=\\\"([^\\\"]+)\\\""
    ]

    for pattern in patterns {
      if let urlString = firstMatch(in: html, pattern: pattern) {
        let decoded = htmlEntityDecoded(urlString)
        if let absolute = absoluteURL(from: decoded, baseURL: baseURL) { return absolute }
      }
    }
    return nil
  }

  private func firstMatch(in text: String, pattern: String) -> String? {
    guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return nil }
    let range = NSRange(location: 0, length: (text as NSString).length)
    guard let match = regex.firstMatch(in: text, options: [], range: range), match.numberOfRanges >= 2 else { return nil }
    let ns = text as NSString
    let value = ns.substring(with: match.range(at: 1))
    return value
  }

  private func absoluteURL(from string: String, baseURL: URL) -> URL? {
    // 절대 URL이면 그대로 반환, 상대 경로면 base를 기준으로 절대화
    if let u = URL(string: string), u.scheme != nil { return u }
    return URL(string: string, relativeTo: baseURL)?.absoluteURL
  }

  private func htmlEntityDecoded(_ string: String) -> String {
    // 간단한 디코딩만 수행 (필요 최소한)
    var result = string
    let entities: [String: String] = [
      "&amp;": "&",
      "&quot;": "\"",
      "&#39;": "'",
      "&lt;": "<",
      "&gt;": ">"
    ]
    for (k, v) in entities { result = result.replacingOccurrences(of: k, with: v) }
    return result
  }
  
  private func finish(cancel: Bool) {
    dismissSheet(animated: true) { [weak self] in
      if cancel {
        self?.extensionContext?.cancelRequest(withError: NSError(domain: "Share", code: NSUserCancelledError))
      } else {
        self?.extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
      }
    }
  }
  
  // MARK: - Favicon Helpers
  private func quickFaviconURL(from url: URL) -> URL? {
    guard let host = url.host else { return nil }
    var comps = URLComponents()
    comps.scheme = url.scheme ?? "https"
    comps.host = host
    comps.path = "/favicon.ico"
    return comps.url
  }
  
  // MARK: - BottomSheet Animations
  private func presentSheet(animated: Bool) {
    view.layoutIfNeeded()
    overlayHeightConstraint.constant = view.bounds.height
    sheetBottomConstraint.constant = 0
    // overlay는 별도의 애니메이션으로 페이드 처리(레이아웃 변화와 분리)
    UIView.animate(withDuration: 0.18, delay: 0, options: [.curveEaseOut], animations: {
      self.overlayView.alpha = 0.25
    }, completion: nil)

    let animations = {
      self.view.layoutIfNeeded()
    }
    if animated {
      UIView.animate(withDuration: 0.28, delay: 0, options: [.curveEaseOut], animations: animations)
    } else {
      animations()
    }
  }
  
  private func dismissSheet(animated: Bool, completion: (() -> Void)? = nil) {
    sheetBottomConstraint.constant = sheetHeight
    overlayHeightConstraint.constant = 0
    // overlay 페이드 아웃을 레이아웃 변화와 분리
    UIView.animate(withDuration: 0.18, delay: 0, options: [.curveEaseIn], animations: {
      self.overlayView.alpha = 0.0
    }, completion: nil)

    let animations = {
      self.view.layoutIfNeeded()
    }
    let done: (Bool) -> Void = { _ in completion?() }
    if animated {
      UIView.animate(withDuration: 0.22, delay: 0, options: [.curveEaseIn], animations: animations, completion: done)
    } else {
      animations()
      completion?()
    }
  }
  
  // MARK: - Gestures
  @objc private func handlePan(_ pan: UIPanGestureRecognizer) {
    let translation = pan.translation(in: view)
    switch pan.state {
    case .changed:
      let offset = max(0, translation.y)
      sheetBottomConstraint.constant = offset
      let progress = min(1.0, offset / sheetHeight)
      overlayHeightConstraint.constant = view.bounds.height * (1.0 - progress)
      overlayView.alpha = 0.25 * (1.0 - progress)
      view.layoutIfNeeded()
    case .ended, .cancelled:
      let velocity = pan.velocity(in: view).y
      let shouldDismiss = (translation.y > sheetHeight * 0.25) || velocity > 1000
      if shouldDismiss {
        dismissSheet(animated: true) { [weak self] in
          self?.extensionContext?.cancelRequest(withError: NSError(domain: "Share", code: NSUserCancelledError))
        }
      } else {
        presentSheet(animated: true)
      }
    default:
      break
    }
  }
  
  // MARK: - Keyboard
  private func observeKeyboard() {
    NotificationCenter.default.addObserver(self, selector: #selector(keyboardChange(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
  }
  
  @objc private func keyboardChange(_ note: Notification) {
    guard let end = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
    let duration = (note.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25
    let curve = (note.userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt) ?? 7

    // 키보드 프레임을 view 좌표계로 변환
    let keyboardFrameInView = view.convert(end, from: nil)
    let keyboardHeight = max(0, view.bounds.height - keyboardFrameInView.origin.y)

    // 키보드가 올라오면 sheet를 위로 올림 (음수 값 사용)
    sheetBottomConstraint.constant = keyboardHeight > 0 ? -keyboardHeight : 0

    UIView.animate(
      withDuration: duration,
      delay: 0,
      options: UIView.AnimationOptions(rawValue: curve << 16),
      animations: { self.view.layoutIfNeeded() }
    )
  }
  
  // MARK: - CollectionView DataSource/Delegate
  func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
    return folders.count
  }

  func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
    let cell = collectionView.dequeueReusableCell(withReuseIdentifier: FolderCell.reuseIdentifier, for: indexPath) as! FolderCell
    cell.configure(name: folders[indexPath.item])
    return cell
  }

  func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
    // 아이콘(44) + 라벨 + 여백 고려
    return CGSize(width: 64, height: 84)
  }
  
  func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
    selectedFolderName = folders[indexPath.item]
    handleDone()
  }
}

// MARK: - Folder Cell (폴더 아이콘 + 폴더명)
final class FolderCell: UICollectionViewCell {
  static let reuseIdentifier = "FolderCell"

  private let iconView: UIView = {
    let view = UIView()
    view.backgroundColor = UIColor.secondarySystemBackground
    view.layer.cornerRadius = 12
    view.layer.masksToBounds = true
    view.layer.borderWidth = 1
    view.layer.borderColor = UIColor.separator.cgColor
    return view
  }()

  private let nameLabel: UILabel = {
    let label = UILabel()
    label.font = UIFont.systemFont(ofSize: 13)
    label.textColor = .label
    label.textAlignment = .center
    label.numberOfLines = 1
    return label
  }()

  override init(frame: CGRect) {
    super.init(frame: frame)
    contentView.addSubview(iconView)
    contentView.addSubview(nameLabel)
    iconView.translatesAutoresizingMaskIntoConstraints = false
    nameLabel.translatesAutoresizingMaskIntoConstraints = false

    NSLayoutConstraint.activate([
      iconView.topAnchor.constraint(equalTo: contentView.topAnchor),
      iconView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
      iconView.widthAnchor.constraint(equalToConstant: 44),
      iconView.heightAnchor.constraint(equalToConstant: 44),

      nameLabel.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 8),
      nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
      nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
      nameLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
    ])

    // 간단한 네모 아이콘을 구성하므로 별도 이미지가 없어도 된다.
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func configure(name: String) {
    nameLabel.text = name
  }
}
