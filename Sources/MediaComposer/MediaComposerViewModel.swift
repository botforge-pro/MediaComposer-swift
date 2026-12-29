import CoreLocation
import Photos
import SwiftUI
import UIKit

@MainActor
@Observable
final class MediaComposerViewModel {
  // MARK: - Public State

  private(set) var assets: [PHAsset] = []
  private(set) var thumbnails: [String: UIImage] = [:]
  private(set) var selectedAssetIDs: [String] = []
  private(set) var hasMoreAssets = true

  let maxSelection: Int

  // MARK: - Private

  private let imageManager = PHCachingImageManager()
  private let thumbnailSize = CGSize(width: 200, height: 200)
  private let pageSize = 50
  private var fetchResult: PHFetchResult<PHAsset>?
  private var libraryObserver: LibraryObserver?

  // MARK: - Init

  init(maxSelection: Int = 1) {
    self.maxSelection = maxSelection
  }

  // MARK: - Public Methods

  func loadMoreIfNeeded(currentAsset: PHAsset) {
    guard hasMoreAssets else { return }
    guard let lastAsset = assets.last else { return }

    if currentAsset.localIdentifier == lastAsset.localIdentifier {
      loadMoreAssets()
    }
  }

  func toggleSelection(asset: PHAsset) {
    let id = asset.localIdentifier

    if let index = selectedAssetIDs.firstIndex(of: id) {
      selectedAssetIDs.remove(at: index)
    } else if selectedAssetIDs.count < maxSelection {
      selectedAssetIDs.append(id)
    } else if maxSelection == 1 {
      selectedAssetIDs = [id]
    }
  }

  func isSelected(asset: PHAsset) -> Bool {
    selectedAssetIDs.contains(asset.localIdentifier)
  }

  func selectionIndex(asset: PHAsset) -> Int? {
    guard let index = selectedAssetIDs.firstIndex(of: asset.localIdentifier) else {
      return nil
    }
    return index + 1
  }

  func loadThumbnail(for asset: PHAsset) {
    let id = asset.localIdentifier
    guard thumbnails[id] == nil else { return }

    let options = PHImageRequestOptions()
    options.isNetworkAccessAllowed = true
    options.deliveryMode = .opportunistic

    imageManager.requestImage(
      for: asset,
      targetSize: thumbnailSize,
      contentMode: .aspectFill,
      options: options
    ) { [weak self] image, _ in
      guard let image else { return }
      Task { @MainActor in
        self?.thumbnails[id] = image
      }
    }
  }

  func loadFullImage(for asset: PHAsset) async throws -> UIImage {
    let options = PHImageRequestOptions()
    options.isNetworkAccessAllowed = true
    options.deliveryMode = .highQualityFormat
    options.isSynchronous = false

    return try await withCheckedThrowingContinuation { continuation in
      imageManager.requestImage(
        for: asset,
        targetSize: PHImageManagerMaximumSize,
        contentMode: .aspectFit,
        options: options
      ) { image, info in
        let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
        guard !isDegraded else { return }

        if let error = info?[PHImageErrorKey] as? Error {
          continuation.resume(throwing: error)
        } else if let image {
          continuation.resume(returning: image)
        } else {
          continuation.resume(
            throwing: NSError(
              domain: "MediaComposer",
              code: -1,
              userInfo: [NSLocalizedDescriptionKey: "PHImageManager returned nil image"]
            ))
        }
      }
    }
  }

  func getSelectedImages() async throws -> [UIImage] {
    var images: [UIImage] = []

    for asset in selectedAssets() {
      let image = try await loadFullImage(for: asset)
      images.append(image)
    }

    return images
  }

  func getFirstCoordinates() -> CLLocationCoordinate2D? {
    selectedAssets().lazy.compactMap(\.location).first?.coordinate
  }

  private func selectedAssets() -> [PHAsset] {
    let found = PHAsset.fetchAssets(withLocalIdentifiers: selectedAssetIDs, options: nil)
    var byID: [String: PHAsset] = [:]
    found.enumerateObjects { asset, _, _ in byID[asset.localIdentifier] = asset }
    return selectedAssetIDs.compactMap { byID[$0] }
  }

  // MARK: - Private Methods

  func loadAssets() {
    if libraryObserver == nil {
      libraryObserver = LibraryObserver { [weak self] change in self?.apply(change) }
    }
    assets = []
    hasMoreAssets = true
    let options = PHFetchOptions()
    options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

    fetchResult = PHAsset.fetchAssets(with: .image, options: options)
    loadMoreAssets()
  }

  private func apply(_ change: PHChange) {
    guard let current = fetchResult, let details = change.changeDetails(for: current) else {
      return
    }
    for asset in details.removedObjects + details.changedObjects {
      thumbnails[asset.localIdentifier] = nil
    }
    let shown = max(assets.count, pageSize)
    fetchResult = details.fetchResultAfterChanges
    loadAssets(upTo: shown)
    let stillThere = Set(selectedAssets().map(\.localIdentifier))
    selectedAssetIDs.removeAll { !stillThere.contains($0) }
  }

  private func loadAssets(upTo count: Int) {
    guard let fetchResult else { return }
    let end = min(count, fetchResult.count)
    assets = (0..<end).map { fetchResult.object(at: $0) }
    hasMoreAssets = end < fetchResult.count
  }

  private func loadMoreAssets() {
    guard let fetchResult else { return }

    let startIndex = assets.count
    let endIndex = min(startIndex + pageSize, fetchResult.count)

    guard startIndex < endIndex else {
      hasMoreAssets = false
      return
    }

    var newAssets: [PHAsset] = []
    for index in startIndex..<endIndex {
      newAssets.append(fetchResult.object(at: index))
    }

    assets.append(contentsOf: newAssets)
    hasMoreAssets = endIndex < fetchResult.count
  }
}

private final class LibraryObserver: NSObject, PHPhotoLibraryChangeObserver {
  private let onChange: @MainActor @Sendable (PHChange) -> Void

  init(onChange: @escaping @MainActor @Sendable (PHChange) -> Void) {
    self.onChange = onChange
    super.init()
    PHPhotoLibrary.shared().register(self)
  }

  deinit {
    PHPhotoLibrary.shared().unregisterChangeObserver(self)
  }

  func photoLibraryDidChange(_ changeInstance: PHChange) {
    let onChange = onChange
    Task { @MainActor in onChange(changeInstance) }
  }
}
