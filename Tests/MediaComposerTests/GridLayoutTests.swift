import Testing

@testable import MediaComposer

struct GridLayoutTests {
  @Test
  func grantedPhotosAndCameraShowBoth() {
    #expect(GridLayout(showCamera: true, photos: .granted, camera: .granted) == .cameraAndPhotos)
    #expect(GridLayout(showCamera: true, photos: .granted, camera: .notAsked) == .cameraAndPhotos)
  }

  @Test
  func aRefusedCameraLeavesOnlyThePhotos() {
    #expect(GridLayout(showCamera: true, photos: .granted, camera: .refused) == .photos)
  }

  @Test
  func refusedPhotosLeaveOnlyTheCamera() {
    #expect(GridLayout(showCamera: true, photos: .refused, camera: .granted) == .camera)
    #expect(GridLayout(showCamera: true, photos: .refused, camera: .notAsked) == .camera)
  }

  @Test
  func nothingLeftShowsNothingButTheAppsBanner() {
    #expect(GridLayout(showCamera: true, photos: .refused, camera: .refused) == .empty)
    #expect(GridLayout(showCamera: false, photos: .refused, camera: .granted) == .empty)
  }

  @Test
  func aComposerWithoutCameraShowsOnlyPhotos() {
    #expect(GridLayout(showCamera: false, photos: .granted, camera: .refused) == .photos)
  }
}
