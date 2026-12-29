/// What the app's answer about one kind of access allows. The composer never asks itself: the app
/// asks when the person starts the action and shows its own banner for a refusal.
public enum MediaComposerAccess: Sendable, Equatable {
  case granted
  /// Not asked yet; only the camera can be in this state, and a tap on its cell asks.
  case notAsked
  case refused
}

enum GridLayout: Equatable {
  case cameraAndPhotos
  case camera
  case photos
  case empty

  init(showCamera: Bool, photos: MediaComposerAccess, camera: MediaComposerAccess) {
    precondition(photos != .notAsked, "The app asks for the photos before it opens the composer")
    let cameraShown = showCamera && camera != .refused
    switch (cameraShown, photos == .granted) {
    case (true, true): self = .cameraAndPhotos
    case (true, false): self = .camera
    case (false, true): self = .photos
    case (false, false): self = .empty
    }
  }
}
